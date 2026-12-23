#include <cstdio>
#include <cstring>
#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  GtkWindow* window;
  FlView* view;
  FlMethodChannel* channel;
  GdkEvent* last_press;
  guint dbus_owner;
  // Ordner aus D-Bus-Aufrufen, bevor die Dart-Seite bereit ist
  gboolean dart_ready;
  FlValue* pending;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// ---------------------------------------------------------------------------
// Fenstersteuerung für die eigene Headerbar (Kanal „verzeichnisopus/window“)

static gboolean on_button_press(GtkWidget* widget, GdkEventButton* event,
                                gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  if (self->last_press != nullptr) gdk_event_free(self->last_press);
  self->last_press = gdk_event_copy(reinterpret_cast<GdkEvent*>(event));
  return FALSE;
}

// Nach dem Start eines Fenster-Drags bekommt Flutter kein „Loslassen“ mehr –
// deshalb eines nachreichen, sonst bleibt die Maus „gedrückt“.
static void send_fake_release(MyApplication* self) {
  if (self->last_press == nullptr) return;
  GdkEvent* release = gdk_event_copy(self->last_press);
  release->type = GDK_BUTTON_RELEASE;
  gtk_main_do_event(release);
  gdk_event_free(release);
}

static void window_method_cb(FlMethodChannel* channel, FlMethodCall* call,
                             gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(call);
  GtkWindow* window = self->window;
  if (strcmp(method, "startDrag") == 0) {
    if (self->last_press != nullptr) {
      GdkEventButton* b = reinterpret_cast<GdkEventButton*>(self->last_press);
      gtk_window_begin_move_drag(window, static_cast<gint>(b->button),
                                 static_cast<gint>(b->x_root),
                                 static_cast<gint>(b->y_root), b->time);
      send_fake_release(self);
    }
  } else if (strcmp(method, "toggleMaximize") == 0) {
    if (gtk_window_is_maximized(window)) {
      gtk_window_unmaximize(window);
    } else {
      gtk_window_maximize(window);
    }
  } else if (strcmp(method, "ready") == 0) {
    self->dart_ready = TRUE;
    if (self->pending != nullptr) {
      if (fl_value_get_length(self->pending) > 0) {
        fl_method_channel_invoke_method(self->channel, "open", self->pending,
                                        nullptr, nullptr, nullptr);
      }
      fl_value_unref(self->pending);
      self->pending = nullptr;
    }
  } else if (strcmp(method, "minimize") == 0) {
    gtk_window_iconify(window);
  } else if (strcmp(method, "close") == 0) {
    gtk_window_close(window);
  } else if (strcmp(method, "showMenu") == 0) {
    GdkWindow* gw = gtk_widget_get_window(GTK_WIDGET(window));
    if (gw != nullptr && self->last_press != nullptr) {
      gdk_window_show_window_menu(gw, self->last_press);
    }
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  fl_method_call_respond_success(call, nullptr, nullptr);
}

// ---------------------------------------------------------------------------
// org.freedesktop.FileManager1 – damit „Im Ordner anzeigen“ aus anderen
// Programmen (Browser-Downloads, Firefox, Thunderbird …) VerzeichnisOpus öffnet.

static const gchar kFileManagerXml[] =
    "<node>"
    "  <interface name='org.freedesktop.FileManager1'>"
    "    <method name='ShowFolders'>"
    "      <arg type='as' name='URIs' direction='in'/>"
    "      <arg type='s' name='StartupId' direction='in'/>"
    "    </method>"
    "    <method name='ShowItems'>"
    "      <arg type='as' name='URIs' direction='in'/>"
    "      <arg type='s' name='StartupId' direction='in'/>"
    "    </method>"
    "    <method name='ShowItemProperties'>"
    "      <arg type='as' name='URIs' direction='in'/>"
    "      <arg type='s' name='StartupId' direction='in'/>"
    "    </method>"
    "  </interface>"
    "</node>";

static void dbus_method_cb(GDBusConnection* connection, const gchar* sender,
                           const gchar* object_path,
                           const gchar* interface_name,
                           const gchar* method_name, GVariant* parameters,
                           GDBusMethodInvocation* invocation,
                           gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  g_autoptr(GVariantIter) iter = nullptr;
  const gchar* startup = nullptr;
  g_variant_get(parameters, "(as&s)", &iter, &startup);
  g_autoptr(FlValue) list = fl_value_new_list();
  const gchar* uri = nullptr;
  const bool items = strcmp(method_name, "ShowFolders") != 0;
  while (g_variant_iter_loop(iter, "&s", &uri)) {
    if (items) {
      // Bei ShowItems den enthaltenden Ordner öffnen
      g_autoptr(GFile) f = g_file_new_for_uri(uri);
      g_autoptr(GFile) parent = g_file_get_parent(f);
      g_autofree gchar* puri = g_file_get_uri(parent != nullptr ? parent : f);
      fl_value_append_take(list, fl_value_new_string(puri));
    } else {
      fl_value_append_take(list, fl_value_new_string(uri));
    }
  }
  if (self->channel != nullptr && self->dart_ready) {
    fl_method_channel_invoke_method(self->channel, "open", list, nullptr,
                                    nullptr, nullptr);
  } else {
    // Per D-Bus gestartet: merken, bis die Oberfläche „ready“ meldet
    if (self->pending == nullptr) self->pending = fl_value_new_list();
    for (size_t i = 0; i < fl_value_get_length(list); i++) {
      fl_value_append(self->pending, fl_value_get_list_value(list, i));
    }
  }
  if (self->window != nullptr) gtk_window_present(self->window);
  g_dbus_method_invocation_return_value(invocation, nullptr);
}

static const GDBusInterfaceVTable kFileManagerVtable = {dbus_method_cb, nullptr,
                                                        nullptr, {nullptr}};

static void on_bus_acquired(GDBusConnection* connection, const gchar* name,
                            gpointer user_data) {
  g_autoptr(GDBusNodeInfo) info =
      g_dbus_node_info_new_for_xml(kFileManagerXml, nullptr);
  if (info == nullptr) return;
  g_dbus_connection_register_object(
      connection, "/org/freedesktop/FileManager1", info->interfaces[0],
      &kFileManagerVtable, user_data, nullptr, nullptr);
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  int width = 1360, height = 860;
  const char* size_env = g_getenv("VO_WINDOW_SIZE");  // z. B. "420x860" für die Handy-Ansicht
  if (size_env != nullptr) sscanf(size_env, "%dx%d", &width, &height);
  gtk_window_set_default_size(window, width, height);
  {
    g_autofree gchar* exe = g_file_read_link("/proc/self/exe", nullptr);
    if (exe != nullptr) {
      g_autofree gchar* dir = g_path_get_dirname(exe);
      g_autofree gchar* icon = g_build_filename(dir, "data", "flutter_assets", "assets", "icon", "icon_256.png", nullptr);
      gtk_window_set_icon_from_file(window, icon, nullptr);
    }
  }

  // Eigene Headerbar (wird in Flutter gezeichnet, wie bei GNOME-Apps):
  // Ein leeres Titelleisten-Widget schaltet die Systemdekoration ab, behält
  // aber Schatten und Größenänderung am Rand (Client-Side Decorations).
  // VO_SYSTEM_TITLEBAR=1 erzwingt die klassische Titelleiste.
  if (g_strcmp0(g_getenv("VO_SYSTEM_TITLEBAR"), "1") != 0) {
    GtkWidget* empty = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    gtk_window_set_titlebar(window, empty);
  }
  self->window = window;

  gtk_window_set_title(window, "VerzeichnisOpus");

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  self->view = view;
  gtk_widget_add_events(GTK_WIDGET(view), GDK_BUTTON_PRESS_MASK);
  g_signal_connect(view, "button-press-event", G_CALLBACK(on_button_press),
                   self);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "verzeichnisopus/window", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->channel, window_method_cb,
                                            self, nullptr);
  self->dbus_owner = g_bus_own_name(
      G_BUS_TYPE_SESSION, "org.freedesktop.FileManager1",
      G_BUS_NAME_OWNER_FLAGS_NONE, on_bus_acquired, nullptr, nullptr, self,
      nullptr);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->pending, fl_value_unref);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_pointer(&self->last_press, gdk_event_free);
  g_clear_object(&self->channel);
  if (self->dbus_owner != 0) {
    g_bus_unown_name(self->dbus_owner);
    self->dbus_owner = 0;
  }
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
