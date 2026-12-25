/*
 * Dateinacht fuer AmigaOS 3.x (68k, MUI 3.8+) und AROS (Zune)
 *
 * Zwei-Listen-Dateimanager mit frei belegbaren Buttonbaenken,
 * in der Tradition der klassischen Amiga-Dateimanager.
 *
 * Lizenz: MIT (siehe LICENSE im Hauptverzeichnis)
 */

#include <exec/types.h>
#include <exec/memory.h>
#include <dos/dos.h>
#include <dos/dosextens.h>
#include <dos/datetime.h>
#include <dos/dostags.h>
#include <libraries/mui.h>
#include <libraries/gadtools.h>
#include <utility/hooks.h>
#include <proto/exec.h>
#include <proto/dos.h>
#include <proto/intuition.h>
#include <proto/muimaster.h>
#include <proto/utility.h>
#include <clib/alib_protos.h>

#include <string.h>
#include <stdio.h>
#include <stdlib.h>

#if !defined(__AROS__) && !defined(IPTR)
#define IPTR ULONG
#endif

#define VERSTR "0.1.0"
static const char vers[] = "$VER: Dateinacht " VERSTR " (25.12.2026) Amiga-Port";

#ifndef MAKE_ID
#define MAKE_ID(a, b, c, d) ((ULONG)(a) << 24 | (ULONG)(b) << 16 | (ULONG)(c) << 8 | (ULONG)(d))
#endif

#ifdef __AROS__
#define BSTR_TO_C(b, out, size)                                          \
    do {                                                                 \
        LONG _l = AROS_BSTR_strlen(b);                                   \
        if (_l > (size) - 1) _l = (size) - 1;                            \
        CopyMem((APTR)AROS_BSTR_ADDR(b), (out), _l);                     \
        (out)[_l] = 0;                                                   \
    } while (0)
#else
#define BSTR_TO_C(b, out, size)                                          \
    do {                                                                 \
        UBYTE *_p = (UBYTE *)BADDR(b);                                   \
        LONG _l = _p[0];                                                 \
        if (_l > (size) - 1) _l = (size) - 1;                            \
        CopyMem(_p + 1, (out), _l);                                      \
        (out)[_l] = 0;                                                   \
    } while (0)
#endif

struct Library *MUIMasterBase = NULL;
#ifndef __AROS__
struct IntuitionBase *IntuitionBase = NULL;
struct Library *UtilityBase = NULL;
#endif

/* ------------------------------------------------------------------ */
/* Datenstrukturen                                                     */
/* ------------------------------------------------------------------ */

#define PATHLEN 512
#define MAX_BTN 48
#define MAX_BANK 8

struct VEntry {
    char name[108];
    LONG size;
    LONG isdir; /* 0 Datei, 1 Verzeichnis, 2 Volume, 3 Assign */
    char sizestr[16];
    char datestr[24];
};

struct Lister {
    Object *list, *path, *badge, *status;
    char path_buf[PATHLEN];
    struct VEntry *ents;
    LONG n, cap;
};

struct Btn {
    char label[32];
    char cmd[16];
    char arg[200];
    LONG bg; /* 0 Standard, 1 Fill, 2 Shine, 3 Halbhell, 4 Markiert */
};

struct Bank {
    char name[32];
    LONG cols;
    LONG n;
    struct Btn b[MAX_BTN];
};

static struct Bank banks[MAX_BANK];
static LONG nbanks = 0, curbank = 0;
static struct Lister L[2];
static LONG source = 0;
static BOOL show_icons = FALSE;
static BOOL confirm_delete = TRUE;

static Object *app, *win, *bankgroup_parent, *bankgroup, *bankcycle, *statusline;
static Object *bankbtn[MAX_BTN];
static char *banknames[MAX_BANK + 1];

/* Befehlstabelle - identisch mit den IDs der Desktop-/Mobil-Version */
struct Cmd { const char *id; const char *name; };
static const struct Cmd cmds[] = {
    {"copy", "Kopieren"},     {"move", "Verschieben"}, {"delete", "Loeschen"},
    {"rename", "Umbenennen"}, {"makedir", "Neues Verz."}, {"duplicate", "Duplizieren"},
    {"all", "Alle"},          {"none", "Keine"},       {"toggle", "Umkehren"},
    {"pattern", "Muster"},    {"parent", "Elternverz."}, {"root", "Wurzel"},
    {"drives", "Laufwerke"},  {"goto", "Gehe zu"},     {"refresh", "Neu lesen"},
    {"swap", "Tauschen"},     {"mirror", "Spiegeln"},  {"dirsize", "Groesse"},
    {"info", "Info"},         {"read", "Lesen"},       {"hexread", "Hex-Lesen"},
    {"show", "Zeigen"},       {"run", "Starten"},      {"shell", "Befehl"},
    {"hidden", "Icons"},      {"bank", "Bank"},        {"editbuttons", "Knoepfe"},
    {"about", "Ueber"},       {"nop", "(nichts)"},     {NULL, NULL}};
#define NCMDS (sizeof(cmds) / sizeof(cmds[0]) - 1)
static char *cmdnames[NCMDS + 1];

enum {
    ID_DUMMY = 1,
    ID_DCLICK0, ID_DCLICK1, ID_SEL0, ID_SEL1, ID_PATH0, ID_PATH1,
    ID_BANKCYCLE, ID_ABOUT, ID_QUIT, ID_EDIT, ID_SAVE, ID_TPL_CLASSIC,
    ID_TPL_MINIMAL, ID_TPL_AMIGA, ID_ICONS, ID_CONFIRM, ID_NEWBANK,
    ID_CENTER = 100,
    ID_BTN = 200
};

/* ------------------------------------------------------------------ */
/* Hilfsfunktionen                                                     */
/* ------------------------------------------------------------------ */

/* get() schreibt immer IPTR (auf AROS x86_64 = 64 Bit) */
static IPTR getv(Object *o, ULONG attr)
{
    IPTR v = 0;
    get(o, attr, &v);
    return v;
}

static void say(const char *fmt, const char *a)
{
    static char buf[300];
    snprintf(buf, sizeof(buf), fmt, a ? a : "");
    if (statusline) set(statusline, MUIA_Text_Contents, (IPTR)buf);
}

static int icmp(const char *a, const char *b)
{
    while (*a && *b) {
        int ca = ToUpper((UBYTE)*a), cb = ToUpper((UBYTE)*b);
        if (ca != cb) return ca - cb;
        a++; b++;
    }
    return (UBYTE)*a - (UBYTE)*b;
}

static BOOL wildmatch(const char *pat, const char *name)
{
    char tok[256];
    LONG len = strlen(pat) * 2 + 2;
    BOOL r = FALSE;
    if (len > (LONG)sizeof(tok)) return FALSE;
    if (ParsePatternNoCase((STRPTR)pat, tok, len) >= 0) r = MatchPatternNoCase(tok, (STRPTR)name);
    return r;
}

static const char *cmd_name(const char *id)
{
    int i;
    for (i = 0; cmds[i].id; i++)
        if (!strcmp(cmds[i].id, id)) return cmds[i].name;
    return id;
}

static LONG cmd_index(const char *id)
{
    LONG i;
    for (i = 0; cmds[i].id; i++)
        if (!strcmp(cmds[i].id, id)) return i;
    return NCMDS - 1;
}

static void fmt_size(LONG s, char *out)
{
    if (s < 10000) sprintf(out, "%ld", (long)s);
    else if (s < 10240000) sprintf(out, "%ldK", (long)(s / 1024));
    else sprintf(out, "%ldM", (long)(s / 1048576));
}

/* ------------------------------------------------------------------ */
/* Lister                                                              */
/* ------------------------------------------------------------------ */

#ifdef __AROS__
AROS_UFH3(IPTR, display_func, AROS_UFHA(struct Hook *, h, A0), AROS_UFHA(char **, arr, A2),
          AROS_UFHA(struct VEntry *, e, A1))
{
    AROS_USERFUNC_INIT
#else
static IPTR display_func(struct Hook *h, char **arr, struct VEntry *e)
{
#endif
    static char namebuf[128];
    if (e) {
        if (e->isdir) {
            snprintf(namebuf, sizeof(namebuf), "\33b%s", e->name);
            arr[0] = namebuf;
        } else {
            arr[0] = e->name;
        }
        arr[1] = e->sizestr;
        arr[2] = e->datestr;
    } else {
        arr[0] = "\33bName";
        arr[1] = "\33bGroesse";
        arr[2] = "\33bDatum";
    }
    return 0;
#ifdef __AROS__
    AROS_USERFUNC_EXIT
#endif
}

static struct Hook display_hook;

static int ent_cmp(const void *a, const void *b)
{
    const struct VEntry *x = a, *y = b;
    if ((x->isdir != 0) != (y->isdir != 0)) return x->isdir ? -1 : 1;
    return icmp(x->name, y->name);
}

static BOOL ensure_cap(struct Lister *l, LONG n)
{
    if (n <= l->cap) return TRUE;
    {
        LONG nc = l->cap ? l->cap * 2 : 128;
        struct VEntry *ne;
        while (nc < n) nc *= 2;
        ne = AllocVec(nc * sizeof(struct VEntry), MEMF_ANY | MEMF_CLEAR);
        if (!ne) return FALSE;
        if (l->ents) {
            CopyMem(l->ents, ne, l->n * sizeof(struct VEntry));
            FreeVec(l->ents);
        }
        l->ents = ne;
        l->cap = nc;
    }
    return TRUE;
}

static void update_status(LONG i)
{
    struct Lister *l = &L[i];
    IPTR id = (IPTR)MUIV_List_NextSelected_Start;
    LONG sel = 0, selbytes = 0, bytes = 0, k;
    char buf[160], a[16], b[16];
    for (k = 0; k < l->n; k++) bytes += l->ents[k].size;
    for (;;) {
        DoMethod(l->list, MUIM_List_NextSelected, (IPTR)&id);
        if ((LONG)id == MUIV_List_NextSelected_End) break;
        sel++;
        selbytes += l->ents[id].size;
    }
    fmt_size(selbytes, a);
    fmt_size(bytes, b);
    snprintf(buf, sizeof(buf), "%ld/%ld ausgewaehlt, %s von %s Bytes", (long)sel, (long)l->n, a, b);
    set(l->status, MUIA_Text_Contents, (IPTR)buf);
}

static void read_volumes(struct Lister *l)
{
    struct DosList *dl;
    l->n = 0;
    dl = LockDosList(LDF_VOLUMES | LDF_ASSIGNS | LDF_READ);
    while ((dl = NextDosEntry(dl, LDF_VOLUMES | LDF_ASSIGNS)) != NULL) {
        struct VEntry *e;
        if (!ensure_cap(l, l->n + 1)) break;
        e = &l->ents[l->n++];
        memset(e, 0, sizeof(*e));
        BSTR_TO_C(dl->dol_Name, e->name, sizeof(e->name) - 2);
        strcat(e->name, ":");
        e->isdir = dl->dol_Type == DLT_VOLUME ? 2 : 3;
        strcpy(e->sizestr, e->isdir == 2 ? "<VOL>" : "<ASN>");
    }
    UnLockDosList(LDF_VOLUMES | LDF_ASSIGNS | LDF_READ);
}

static void read_dir(LONG i, const char *path)
{
    struct Lister *l = &L[i];
    BPTR lock;
    struct FileInfoBlock *fib;

    set(l->list, MUIA_List_Quiet, TRUE);
    DoMethod(l->list, MUIM_List_Clear);

    if (!path[0]) {
        l->path_buf[0] = 0;
        read_volumes(l);
    } else {
        lock = Lock((STRPTR)path, SHARED_LOCK);
        if (!lock) {
            say("Kein Zugriff auf %s", path);
            set(l->list, MUIA_List_Quiet, FALSE);
            return;
        }
        NameFromLock(lock, l->path_buf, PATHLEN);
        l->n = 0;
        fib = AllocDosObject(DOS_FIB, NULL);
        if (fib && Examine(lock, fib)) {
            while (ExNext(lock, fib)) {
                struct VEntry *e;
                struct DateTime dt;
                char d[16], t[16];
                LONG nl = strlen(fib->fib_FileName);
                if (!show_icons && nl > 5 && !icmp(fib->fib_FileName + nl - 5, ".info")) continue;
                if (!ensure_cap(l, l->n + 1)) break;
                e = &l->ents[l->n++];
                memset(e, 0, sizeof(*e));
                strncpy(e->name, fib->fib_FileName, sizeof(e->name) - 1);
                e->isdir = fib->fib_DirEntryType > 0 ? 1 : 0;
                e->size = e->isdir ? 0 : fib->fib_Size;
                if (e->isdir) strcpy(e->sizestr, "<DIR>");
                else fmt_size(e->size, e->sizestr);
                memset(&dt, 0, sizeof(dt));
                dt.dat_Stamp = fib->fib_Date;
                dt.dat_Format = FORMAT_CDN;
                dt.dat_StrDate = d;
                dt.dat_StrTime = t;
                d[0] = t[0] = 0;
                DateToStr(&dt);
                t[5] = 0;
                snprintf(e->datestr, sizeof(e->datestr), "%s %s", d, t);
            }
        }
        if (fib) FreeDosObject(DOS_FIB, fib);
        UnLock(lock);
        qsort(l->ents, l->n, sizeof(struct VEntry), ent_cmp);
    }
    {
        LONG k;
        for (k = 0; k < l->n; k++) DoMethod(l->list, MUIM_List_InsertSingle, (IPTR)&l->ents[k], MUIV_List_Insert_Bottom);
    }
    set(l->list, MUIA_List_Quiet, FALSE);
    set(l->path, MUIA_String_Contents, (IPTR)(l->path_buf[0] ? l->path_buf : "Laufwerke"));
    update_status(i);
}

static void refresh(LONG i)
{
    char p[PATHLEN];
    strcpy(p, L[i].path_buf);
    read_dir(i, p);
}

static void set_source(LONG i)
{
    source = i;
    set(L[i].badge, MUIA_Text_Contents, (IPTR)"\33c\33bQUELLE");
    set(L[1 - i].badge, MUIA_Text_Contents, (IPTR)"\33c\33bZIEL");
    set(L[i].badge, MUIA_Background, MUII_FILL);
    set(L[1 - i].badge, MUIA_Background, MUII_BACKGROUND);
}

static void go_parent(LONG i)
{
    struct Lister *l = &L[i];
    char p[PATHLEN];
    LONG n = strlen(l->path_buf);
    if (!n) return;
    if (l->path_buf[n - 1] == ':') { /* Wurzel -> Laufwerksliste */
        read_dir(i, "");
        return;
    }
    strcpy(p, l->path_buf);
    *(PathPart(p)) = 0;
    read_dir(i, p);
}

static void go_root(LONG i)
{
    char p[PATHLEN], *c;
    strcpy(p, L[i].path_buf);
    c = strchr(p, ':');
    if (c) c[1] = 0;
    read_dir(i, p);
}

/* Liefert eine Liste der ausgewaehlten Eintraege (Indizes), Ende mit -1 */
static LONG *selection(LONG i, LONG *count)
{
    struct Lister *l = &L[i];
    IPTR id = (IPTR)MUIV_List_NextSelected_Start;
    LONG n = 0, *arr;
    arr = AllocVec((l->n + 1) * sizeof(LONG), MEMF_ANY);
    if (!arr) return NULL;
    for (;;) {
        DoMethod(l->list, MUIM_List_NextSelected, (IPTR)&id);
        if ((LONG)id == MUIV_List_NextSelected_End) break;
        arr[n++] = id;
    }
    arr[n] = -1;
    *count = n;
    return arr;
}

static void full_path(LONG i, LONG idx, char *out)
{
    strcpy(out, L[i].path_buf);
    AddPart(out, L[i].ents[idx].name, PATHLEN);
}

/* ------------------------------------------------------------------ */
/* Dateioperationen                                                    */
/* ------------------------------------------------------------------ */

static BOOL user_abort(void)
{
    return (SetSignal(0, SIGBREAKF_CTRL_C) & SIGBREAKF_CTRL_C) != 0;
}

static BOOL copy_file(const char *src, const char *dst)
{
    BPTR in, out;
    APTR buf;
    LONG n;
    BOOL ok = TRUE;
    in = Open((STRPTR)src, MODE_OLDFILE);
    if (!in) return FALSE;
    out = Open((STRPTR)dst, MODE_NEWFILE);
    if (!out) { Close(in); return FALSE; }
    buf = AllocVec(65536, MEMF_ANY);
    if (!buf) { Close(in); Close(out); return FALSE; }
    while ((n = Read(in, buf, 65536)) > 0) {
        if (Write(out, buf, n) != n) { ok = FALSE; break; }
    }
    if (n < 0) ok = FALSE;
    FreeVec(buf);
    Close(in);
    Close(out);
    if (ok) {
        struct FileInfoBlock *fib = AllocDosObject(DOS_FIB, NULL);
        BPTR lk = Lock((STRPTR)src, SHARED_LOCK);
        if (fib && lk && Examine(lk, fib)) {
            UnLock(lk);
            lk = 0;
            SetFileDate((STRPTR)dst, &fib->fib_Date);
            SetProtection((STRPTR)dst, fib->fib_Protection);
            if (fib->fib_Comment[0]) SetComment((STRPTR)dst, fib->fib_Comment);
        }
        if (lk) UnLock(lk);
        if (fib) FreeDosObject(DOS_FIB, fib);
    } else {
        DeleteFile((STRPTR)dst);
    }
    return ok;
}

struct NameNode { struct NameNode *next; char name[108]; };

static struct NameNode *list_names(const char *dir)
{
    struct NameNode *head = NULL;
    BPTR lock = Lock((STRPTR)dir, SHARED_LOCK);
    struct FileInfoBlock *fib = AllocDosObject(DOS_FIB, NULL);
    if (lock && fib && Examine(lock, fib)) {
        while (ExNext(lock, fib)) {
            struct NameNode *nn = AllocVec(sizeof(*nn), MEMF_ANY);
            if (!nn) break;
            strncpy(nn->name, fib->fib_FileName, sizeof(nn->name) - 1);
            nn->name[sizeof(nn->name) - 1] = 0;
            nn->next = head;
            head = nn;
        }
    }
    if (fib) FreeDosObject(DOS_FIB, fib);
    if (lock) UnLock(lock);
    return head;
}

static void free_names(struct NameNode *n)
{
    while (n) { struct NameNode *x = n->next; FreeVec(n); n = x; }
}

static BOOL is_dir(const char *path)
{
    BOOL r = FALSE;
    BPTR lock = Lock((STRPTR)path, SHARED_LOCK);
    struct FileInfoBlock *fib = AllocDosObject(DOS_FIB, NULL);
    if (lock && fib && Examine(lock, fib)) r = fib->fib_DirEntryType > 0;
    if (fib) FreeDosObject(DOS_FIB, fib);
    if (lock) UnLock(lock);
    return r;
}

static BOOL exists(const char *path)
{
    BPTR lock = Lock((STRPTR)path, SHARED_LOCK);
    if (lock) { UnLock(lock); return TRUE; }
    return FALSE;
}

static BOOL delete_any(const char *path)
{
    if (user_abort()) return FALSE;
    if (is_dir(path)) {
        struct NameNode *names = list_names(path), *n;
        char *sub = AllocVec(PATHLEN, MEMF_ANY);
        BOOL ok = sub != NULL;
        for (n = names; n && ok; n = n->next) {
            strcpy(sub, path);
            AddPart(sub, n->name, PATHLEN);
            ok = delete_any(sub);
        }
        free_names(names);
        if (sub) FreeVec(sub);
        if (!ok) return FALSE;
    }
    SetProtection((STRPTR)path, 0);
    return DeleteFile((STRPTR)path) != 0;
}

static BOOL copy_any(const char *src, const char *dst)
{
    if (user_abort()) return FALSE;
    say("Kopiere %s ...", FilePart((STRPTR)src));
    if (is_dir(src)) {
        struct NameNode *names, *n;
        char *a, *b;
        BOOL ok = TRUE;
        if (!exists(dst)) {
            BPTR lk = CreateDir((STRPTR)dst);
            if (!lk) return FALSE;
            UnLock(lk);
        }
        names = list_names(src);
        a = AllocVec(PATHLEN, MEMF_ANY);
        b = AllocVec(PATHLEN, MEMF_ANY);
        if (!a || !b) ok = FALSE;
        for (n = names; n && ok; n = n->next) {
            strcpy(a, src);
            AddPart(a, n->name, PATHLEN);
            strcpy(b, dst);
            AddPart(b, n->name, PATHLEN);
            ok = copy_any(a, b);
        }
        free_names(names);
        if (a) FreeVec(a);
        if (b) FreeVec(b);
        return ok;
    }
    return copy_file(src, dst);
}

/* ------------------------------------------------------------------ */
/* Requester                                                           */
/* ------------------------------------------------------------------ */

static BOOL ask_yes(const char *title, const char *text)
{
    return MUI_Request(app, win, 0, (STRPTR)title, "*_Ja|_Nein", "%s", (IPTR)text) == 1;
}

static void inform(const char *title, const char *text)
{
    MUI_Request(app, win, 0, (STRPTR)title, "*_OK", "%s", (IPTR)text);
}

/* Modaler Texteingabe-Requester. Liefert TRUE bei OK. */
static BOOL ask_string(const char *title, const char *label, char *buf, LONG size)
{
    Object *w, *str, *ok, *cancel;
    BOOL result = FALSE, running = TRUE;
    ULONG sigs = 0;

    w = WindowObject,
        MUIA_Window_Title, (IPTR)title,
        MUIA_Window_RefWindow, (IPTR)win,
        MUIA_Window_LeftEdge, MUIV_Window_LeftEdge_Centered,
        MUIA_Window_TopEdge, MUIV_Window_TopEdge_Centered,
        MUIA_Window_Width, MUIV_Window_Width_Visible(40),
        WindowContents, VGroup,
            Child, TextObject, MUIA_Text_Contents, (IPTR)label, End,
            Child, str = StringObject, StringFrame, MUIA_String_Contents, (IPTR)buf,
                MUIA_String_MaxLen, size, End,
            Child, HGroup,
                Child, ok = SimpleButton("_OK"),
                Child, HSpace(0),
                Child, cancel = SimpleButton("_Abbrechen"),
            End,
        End,
    End;
    if (!w) return FALSE;
    DoMethod(app, OM_ADDMEMBER, (IPTR)w);
    DoMethod(ok, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9001);
    DoMethod(str, MUIM_Notify, MUIA_String_Acknowledge, MUIV_EveryTime, (IPTR)app, 2, MUIM_Application_ReturnID, 9001);
    DoMethod(cancel, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9002);
    DoMethod(w, MUIM_Notify, MUIA_Window_CloseRequest, TRUE, (IPTR)app, 2, MUIM_Application_ReturnID, 9002);
    set(win, MUIA_Window_Sleep, TRUE);
    set(w, MUIA_Window_ActiveObject, (IPTR)str);
    set(w, MUIA_Window_Open, TRUE);
    while (running) {
        ULONG id = DoMethod(app, MUIM_Application_NewInput, (IPTR)&sigs);
        if (id == 9001) {
            STRPTR s = NULL;
            s = (STRPTR)getv(str, MUIA_String_Contents);
            if (s) { strncpy(buf, s, size - 1); buf[size - 1] = 0; }
            result = TRUE;
            running = FALSE;
        } else if (id == 9002 || id == (ULONG)MUIV_Application_ReturnID_Quit) {
            running = FALSE;
        }
        if (running && sigs) sigs = Wait(sigs);
    }
    set(w, MUIA_Window_Open, FALSE);
    set(win, MUIA_Window_Sleep, FALSE);
    DoMethod(app, OM_REMMEMBER, (IPTR)w);
    MUI_DisposeObject(w);
    return result;
}

/* ------------------------------------------------------------------ */
/* Externe Programme                                                   */
/* ------------------------------------------------------------------ */

static void run_cmd(const char *cmd, BOOL window)
{
    BPTR out = Open(window ? "CON:20/20/600/200/Dateinacht/AUTO/CLOSE/WAIT" : "NIL:", MODE_NEWFILE);
    if (!out) return;
    if (SystemTags((STRPTR)cmd, SYS_Input, (IPTR)out, SYS_Output, 0, SYS_Asynch, TRUE, NP_StackSize, 32768, TAG_DONE) == -1)
        Close(out);
}

static void expand(const char *tpl, char *out, LONG size)
{
    LONG o = 0, cnt, k;
    LONG *sel = selection(source, &cnt);
    char p[PATHLEN];
    while (*tpl && o < size - 1) {
        if (tpl[0] == '{' && tpl[1] && tpl[2] == '}') {
            char c = tpl[1];
            p[0] = 0;
            if (c == 's') strcpy(p, L[source].path_buf);
            else if (c == 'd') strcpy(p, L[1 - source].path_buf);
            else if ((c == 'f' || c == 'n') && sel && cnt > 0) {
                if (c == 'f') full_path(source, sel[0], p);
                else strcpy(p, L[source].ents[sel[0]].name);
            } else if ((c == 'F' || c == 'N') && sel) {
                for (k = 0; k < cnt && strlen(p) < PATHLEN - 120; k++) {
                    char q[PATHLEN];
                    if (c == 'F') full_path(source, sel[k], q);
                    else strcpy(q, L[source].ents[sel[k]].name);
                    strcat(p, "\"");
                    strcat(p, q);
                    strcat(p, "\" ");
                }
            }
            for (k = 0; p[k] && o < size - 1; k++) out[o++] = p[k];
            tpl += 3;
        } else {
            out[o++] = *tpl++;
        }
    }
    out[o] = 0;
    if (sel) FreeVec(sel);
}

/* ------------------------------------------------------------------ */
/* Buttonbaenke                                                        */
/* ------------------------------------------------------------------ */

static void add_btn(struct Bank *b, const char *label, const char *cmd, const char *arg, LONG bg)
{
    struct Btn *x;
    if (b->n >= MAX_BTN) return;
    x = &b->b[b->n++];
    strncpy(x->label, label, sizeof(x->label) - 1);
    strncpy(x->cmd, cmd, sizeof(x->cmd) - 1);
    strncpy(x->arg, arg ? arg : "", sizeof(x->arg) - 1);
    x->bg = bg;
}

static struct Bank *new_bank(const char *name, LONG cols)
{
    struct Bank *b;
    if (nbanks >= MAX_BANK) return NULL;
    b = &banks[nbanks++];
    memset(b, 0, sizeof(*b));
    strncpy(b->name, name, sizeof(b->name) - 1);
    b->cols = cols;
    return b;
}

static void template_classic(void)
{
    struct Bank *b;
    nbanks = 0;
    b = new_bank("Dateien", 8);
    add_btn(b, "Kopieren", "copy", "", 1);
    add_btn(b, "Verschieben", "move", "", 1);
    add_btn(b, "Umbenennen", "rename", "", 2);
    add_btn(b, "Loeschen", "delete", "", 4);
    add_btn(b, "Neues Verz.", "makedir", "", 0);
    add_btn(b, "Info", "info", "", 0);
    add_btn(b, "Lesen", "read", "", 3);
    add_btn(b, "Zeigen", "show", "", 3);
    add_btn(b, "Alle", "all", "", 2);
    add_btn(b, "Keine", "none", "", 2);
    add_btn(b, "Muster", "pattern", "", 2);
    add_btn(b, "Groesse", "dirsize", "", 0);
    add_btn(b, "Hex-Lesen", "hexread", "", 3);
    add_btn(b, "Duplizieren", "duplicate", "", 0);
    add_btn(b, "Starten", "run", "", 1);
    add_btn(b, "Laufwerke", "drives", "", 4);
    b = new_bank("Extras", 8);
    add_btn(b, "LhA packen", "shell", "cd \"{s}\"\nlha a \"{d}/Archiv.lha\" {N}", 1);
    add_btn(b, "LhA entp.", "shell", "cd \"{d}\"\nlha x \"{f}\"", 1);
    add_btn(b, "Tauschen", "swap", "", 0);
    add_btn(b, "Spiegeln", "mirror", "", 0);
    add_btn(b, "Icons", "hidden", "", 0);
    add_btn(b, "Version", "shell", "version \"{f}\" FULL", 3);
    add_btn(b, "Shell", "shell", "NewShell \"CON:0/20/640/200/Shell/CLOSE\" FROM S:Shell-Startup", 4);
    add_btn(b, "Knoepfe", "editbuttons", "", 4);
}

static void template_minimal(void)
{
    struct Bank *b;
    nbanks = 0;
    b = new_bank("Basis", 8);
    add_btn(b, "Kopieren", "copy", "", 0);
    add_btn(b, "Verschieben", "move", "", 0);
    add_btn(b, "Umbenennen", "rename", "", 0);
    add_btn(b, "Loeschen", "delete", "", 0);
    add_btn(b, "Neu", "makedir", "", 0);
    add_btn(b, "Info", "info", "", 0);
    add_btn(b, "Lesen", "read", "", 0);
    add_btn(b, "Alle", "all", "", 0);
}

static void template_amiga(void)
{
    struct Bank *b;
    template_classic();
    b = new_bank("Amiga", 8);
    add_btn(b, "ADF -> DF0", "shell", "ADFBlitzer \"{f}\" DF0:", 1);
    add_btn(b, "WHDLoad", "shell", "cd \"{s}\"\nWHDLoad \"{f}\"", 1);
    add_btn(b, "Protect +s", "shell", "Protect \"{f}\" +s", 2);
    add_btn(b, "Protect +e", "shell", "Protect \"{f}\" +e", 2);
    add_btn(b, "Type", "shell", "Type \"{f}\"", 3);
    add_btn(b, "SnoopDos", "shell", "Run >NIL: SYS:Utilities/SnoopDos", 3);
    add_btn(b, "Avail", "shell", "Avail", 0);
    add_btn(b, "Assign", "shell", "Assign", 0);
}

static const char *cfgname_env = "ENV:Dateinacht.buttons";
static const char *cfgname_arc = "ENVARC:Dateinacht.buttons";

/* Format:  BANK Name|Spalten
 *          BTN  Beschriftung|befehl|farbe|argument   (\n im Argument als \\n) */
static void save_config(const char *name)
{
    BPTR f = Open((STRPTR)name, MODE_NEWFILE);
    LONG i, k;
    char line[400];
    if (!f) return;
    FPuts(f, "# Dateinacht Buttons (Amiga)\n");
    sprintf(line, "OPT %ld %ld\n", (long)show_icons, (long)confirm_delete);
    FPuts(f, line);
    for (i = 0; i < nbanks; i++) {
        snprintf(line, sizeof(line), "BANK %s|%ld\n", banks[i].name, (long)banks[i].cols);
        FPuts(f, line);
        for (k = 0; k < banks[i].n; k++) {
            struct Btn *b = &banks[i].b[k];
            char arg[220], *s = b->arg, *d = arg;
            while (*s && d < arg + sizeof(arg) - 3) {
                if (*s == '\n') { *d++ = '\\'; *d++ = 'n'; s++; }
                else *d++ = *s++;
            }
            *d = 0;
            snprintf(line, sizeof(line), "BTN %s|%s|%ld|%s\n", b->label, b->cmd, (long)b->bg, arg);
            FPuts(f, line);
        }
    }
    Close(f);
}

static BOOL load_config(const char *name)
{
    BPTR f = Open((STRPTR)name, MODE_OLDFILE);
    char line[400];
    struct Bank *cur = NULL;
    if (!f) return FALSE;
    nbanks = 0;
    while (FGets(f, line, sizeof(line))) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        if (!strncmp(line, "OPT ", 4)) {
            long a = 0, b = 1;
            sscanf(line + 4, "%ld %ld", &a, &b);
            show_icons = a;
            confirm_delete = b;
        } else if (!strncmp(line, "BANK ", 5)) {
            char *bar = strchr(line + 5, '|');
            LONG cols = 8;
            if (bar) { *bar = 0; cols = atol(bar + 1); }
            if (cols < 1 || cols > 16) cols = 8;
            cur = new_bank(line + 5, cols);
        } else if (!strncmp(line, "BTN ", 4) && cur) {
            char *f1 = line + 4, *f2, *f3, *f4, arg[220], *s, *d;
            f2 = strchr(f1, '|'); if (!f2) continue; *f2++ = 0;
            f3 = strchr(f2, '|'); if (!f3) continue; *f3++ = 0;
            f4 = strchr(f3, '|'); if (!f4) continue; *f4++ = 0;
            for (s = f4, d = arg; *s && d < arg + sizeof(arg) - 1; s++) {
                if (s[0] == '\\' && s[1] == 'n') { *d++ = '\n'; s++; }
                else *d++ = *s;
            }
            *d = 0;
            add_btn(cur, f1, f2, arg, atol(f3));
        }
    }
    Close(f);
    if (nbanks == 0) return FALSE;
    return TRUE;
}

static const IPTR bgs[] = {MUII_ButtonBack, MUII_FILL, MUII_SHINE, MUII_HSHINEBACK, MUII_MARKSHINE};

static Object *make_bankgroup(void)
{
    struct Bank *b = &banks[curbank];
    Object *g;
    LONG i, cols = b->cols;
    g = MUI_NewObject(MUIC_Group, MUIA_Group_Columns, cols, MUIA_Group_SameWidth, TRUE,
                      MUIA_Group_Spacing, 2, TAG_DONE);
    if (!g) return NULL;
    for (i = 0; i < b->n; i++) {
        LONG bg = b->b[i].bg;
        if (bg < 0 || bg > 4) bg = 0;
        bankbtn[i] = TextObject,
            ButtonFrame,
            MUIA_Background, bgs[bg],
            MUIA_Text_Contents, (IPTR)b->b[i].label,
            MUIA_Text_PreParse, (IPTR)"\33c",
            MUIA_InputMode, MUIV_InputMode_RelVerify,
            MUIA_CycleChain, 1,
            MUIA_ShortHelp, (IPTR)cmd_name(b->b[i].cmd),
        End;
        if (bankbtn[i]) {
            DoMethod(g, OM_ADDMEMBER, (IPTR)bankbtn[i]);
            DoMethod(bankbtn[i], MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, ID_BTN + i);
        }
    }
    /* Reihe auffuellen, damit die Spalten gleich breit bleiben */
    for (; i % cols; i++) DoMethod(g, OM_ADDMEMBER, (IPTR)HVSpace);
    return g;
}

static void rebuild_bank(void)
{
    Object *ng;
    LONG i;
    if (curbank >= nbanks) curbank = 0;
    for (i = 0; i < nbanks; i++) banknames[i] = banks[i].name;
    banknames[nbanks] = NULL;
    DoMethod(bankgroup_parent, MUIM_Group_InitChange);
    if (bankgroup) {
        DoMethod(bankgroup_parent, OM_REMMEMBER, (IPTR)bankgroup);
        MUI_DisposeObject(bankgroup);
    }
    if (bankcycle) {
        DoMethod(bankgroup_parent, OM_REMMEMBER, (IPTR)bankcycle);
        MUI_DisposeObject(bankcycle);
    }
    bankcycle = MUI_MakeObject(MUIO_Cycle, (IPTR)"_Bank", (IPTR)banknames);
    if (bankcycle) {
        set(bankcycle, MUIA_Cycle_Active, curbank);
        DoMethod(bankgroup_parent, OM_ADDMEMBER, (IPTR)bankcycle);
        DoMethod(bankcycle, MUIM_Notify, MUIA_Cycle_Active, MUIV_EveryTime, (IPTR)app, 2,
                 MUIM_Application_ReturnID, ID_BANKCYCLE);
    }
    ng = make_bankgroup();
    if (ng) DoMethod(bankgroup_parent, OM_ADDMEMBER, (IPTR)ng);
    bankgroup = ng;
    DoMethod(bankgroup_parent, MUIM_Group_ExitChange);
}

/* ------------------------------------------------------------------ */
/* Button-Editor                                                       */
/* ------------------------------------------------------------------ */

static void edit_buttons(void)
{
    Object *w, *lv, *lab, *cyc, *arg, *bgc, *bname, *bcols, *badd, *bdel, *bup, *bdown, *bapply, *bclose;
    static char *bgnames[] = {"Standard", "Fuellung", "Hell", "Halbhell", "Markiert", NULL};
    struct Bank *b = &banks[curbank];
    BOOL running = TRUE, dirty = FALSE;
    ULONG sigs = 0;
    LONG i, act = 0;
    char colsbuf[16];

    for (i = 0; i < (LONG)NCMDS; i++) cmdnames[i] = (char *)cmds[i].name;
    cmdnames[NCMDS] = NULL;
    sprintf(colsbuf, "%ld", (long)b->cols);

    w = WindowObject,
        MUIA_Window_Title, (IPTR)"Knoepfe bearbeiten",
        MUIA_Window_ID, MAKE_ID('V', 'O', 'E', 'D'),
        MUIA_Window_RefWindow, (IPTR)win,
        WindowContents, VGroup,
            Child, HGroup,
                Child, Label2("Bank:"),
                Child, bname = StringObject, StringFrame, MUIA_String_Contents, (IPTR)b->name, MUIA_String_MaxLen, 31, End,
                Child, Label2("Spalten:"),
                Child, bcols = StringObject, StringFrame, MUIA_String_Contents, (IPTR)colsbuf,
                    MUIA_String_Accept, (IPTR)"0123456789", MUIA_String_MaxLen, 3, MUIA_FixWidthTxt, (IPTR)"0000", End,
            End,
            Child, HGroup,
                Child, lv = ListviewObject, MUIA_Listview_List, ListObject, InputListFrame,
                    MUIA_List_ConstructHook, MUIV_List_ConstructHook_String,
                    MUIA_List_DestructHook, MUIV_List_DestructHook_String, End,
                End,
                Child, VGroup,
                    Child, ColGroup(2),
                        Child, Label2("Text:"),
                        Child, lab = StringObject, StringFrame, MUIA_String_MaxLen, 31, End,
                        Child, Label1("Befehl:"),
                        Child, cyc = MUI_MakeObject(MUIO_Cycle, NULL, (IPTR)cmdnames),
                        Child, Label2("Argument:"),
                        Child, arg = StringObject, StringFrame, MUIA_String_MaxLen, 199, End,
                        Child, Label1("Farbe:"),
                        Child, bgc = MUI_MakeObject(MUIO_Cycle, NULL, (IPTR)bgnames),
                    End,
                    Child, TextObject, MUIA_Text_Contents, (IPTR)
                        "Platzhalter: {f} erste Datei, {F} alle,\n{s} Quelle, {d} Ziel, {n}/{N} Namen.\n\\n trennt Zeilen.", End,
                    Child, ColGroup(3),
                        Child, badd = SimpleButton("_Neu"),
                        Child, bup = SimpleButton("_Hoch"),
                        Child, bapply = SimpleButton("_Uebernehmen"),
                        Child, bdel = SimpleButton("_Loeschen"),
                        Child, bdown = SimpleButton("_Runter"),
                        Child, bclose = SimpleButton("_Schliessen"),
                    End,
                    Child, VSpace(0),
                End,
            End,
        End,
    End;
    if (!w) return;
    DoMethod(app, OM_ADDMEMBER, (IPTR)w);
    for (i = 0; i < b->n; i++) DoMethod(lv, MUIM_List_InsertSingle, (IPTR)b->b[i].label, MUIV_List_Insert_Bottom);
    DoMethod(lv, MUIM_Notify, MUIA_List_Active, MUIV_EveryTime, (IPTR)app, 2, MUIM_Application_ReturnID, 9101);
    DoMethod(badd, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9102);
    DoMethod(bdel, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9103);
    DoMethod(bup, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9104);
    DoMethod(bdown, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9105);
    DoMethod(bapply, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9106);
    DoMethod(bclose, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, 9107);
    DoMethod(w, MUIM_Notify, MUIA_Window_CloseRequest, TRUE, (IPTR)app, 2, MUIM_Application_ReturnID, 9107);
    set(lv, MUIA_List_Active, 0);
    set(w, MUIA_Window_Open, TRUE);

    while (running) {
        ULONG id = DoMethod(app, MUIM_Application_NewInput, (IPTR)&sigs);
        LONG a = 0;
        a = (LONG)getv(lv, MUIA_List_Active);
        switch (id) {
        case 9101:
            act = a;
            if (act >= 0 && act < b->n) {
                set(lab, MUIA_String_Contents, (IPTR)b->b[act].label);
                set(arg, MUIA_String_Contents, (IPTR)b->b[act].arg);
                set(cyc, MUIA_Cycle_Active, cmd_index(b->b[act].cmd));
                set(bgc, MUIA_Cycle_Active, b->b[act].bg);
            }
            break;
        case 9102:
            if (b->n < MAX_BTN) {
                add_btn(b, "Neu", "nop", "", 0);
                DoMethod(lv, MUIM_List_InsertSingle, (IPTR)"Neu", MUIV_List_Insert_Bottom);
                set(lv, MUIA_List_Active, b->n - 1);
                dirty = TRUE;
            }
            break;
        case 9103:
            if (a >= 0 && a < b->n) {
                for (i = a; i < b->n - 1; i++) b->b[i] = b->b[i + 1];
                b->n--;
                DoMethod(lv, MUIM_List_Remove, a);
                dirty = TRUE;
            }
            break;
        case 9104:
        case 9105: {
            LONG j = id == 9104 ? a - 1 : a + 1;
            if (a >= 0 && j >= 0 && a < b->n && j < b->n) {
                struct Btn t = b->b[a];
                b->b[a] = b->b[j];
                b->b[j] = t;
                DoMethod(lv, MUIM_List_Exchange, a, j);
                set(lv, MUIA_List_Active, j);
                dirty = TRUE;
            }
            break;
        }
        case 9106:
            if (a >= 0 && a < b->n) {
                STRPTR s = NULL;
                LONG c = 0, g = 0;
                s = (STRPTR)getv(lab, MUIA_String_Contents);
                if (s) strncpy(b->b[a].label, s, sizeof(b->b[a].label) - 1);
                s = (STRPTR)getv(arg, MUIA_String_Contents);
                if (s) {
                    /* "\n" im Eingabefeld wird zu echtem Zeilenumbruch */
                    char *d = b->b[a].arg;
                    LONG k = 0;
                    while (*s && k < (LONG)sizeof(b->b[a].arg) - 1) {
                        if (s[0] == '\\' && s[1] == 'n') { d[k++] = '\n'; s += 2; }
                        else d[k++] = *s++;
                    }
                    d[k] = 0;
                }
                c = (LONG)getv(cyc, MUIA_Cycle_Active);
                g = (LONG)getv(bgc, MUIA_Cycle_Active);
                strncpy(b->b[a].cmd, cmds[c].id, sizeof(b->b[a].cmd) - 1);
                b->b[a].bg = g;
                DoMethod(lv, MUIM_List_Remove, a);
                DoMethod(lv, MUIM_List_InsertSingle, (IPTR)b->b[a].label, a);
                set(lv, MUIA_List_Active, a);
            }
            {
                STRPTR s = NULL;
                s = (STRPTR)getv(bname, MUIA_String_Contents);
                if (s && *s) strncpy(b->name, s, sizeof(b->name) - 1);
                s = (STRPTR)getv(bcols, MUIA_String_Contents);
                if (s && atol(s) >= 1 && atol(s) <= 16) b->cols = atol(s);
            }
            dirty = TRUE;
            break;
        case 9107:
        case (ULONG)MUIV_Application_ReturnID_Quit:
            running = FALSE;
            break;
        }
        if (running && sigs) sigs = Wait(sigs);
    }
    set(w, MUIA_Window_Open, FALSE);
    DoMethod(app, OM_REMMEMBER, (IPTR)w);
    MUI_DisposeObject(w);
    if (dirty) {
        rebuild_bank();
        save_config(cfgname_env);
        say("Knoepfe geaendert. Mit \"Speichern\" dauerhaft sichern.", NULL);
    }
}

/* ------------------------------------------------------------------ */
/* Befehle                                                             */
/* ------------------------------------------------------------------ */

static void do_transfer(BOOL move)
{
    LONG cnt, k, done = 0, *sel;
    char src[PATHLEN], dst[PATHLEN];
    struct Lister *d = &L[1 - source];
    if (!d->path_buf[0] || !L[source].path_buf[0]) { say("Bitte zuerst ein Verzeichnis oeffnen.", NULL); return; }
    if (!icmp(d->path_buf, L[source].path_buf)) { say("Quelle und Ziel sind gleich.", NULL); return; }
    sel = selection(source, &cnt);
    if (!sel || !cnt) { say("Nichts ausgewaehlt.", NULL); if (sel) FreeVec(sel); return; }
    set(app, MUIA_Application_Sleep, TRUE);
    for (k = 0; k < cnt; k++) {
        full_path(source, sel[k], src);
        strcpy(dst, d->path_buf);
        AddPart(dst, L[source].ents[sel[k]].name, PATHLEN);
        if (exists(dst)) {
            char q[PATHLEN + 64];
            snprintf(q, sizeof(q), "\"%s\" existiert bereits.\nUeberschreiben?", L[source].ents[sel[k]].name);
            set(app, MUIA_Application_Sleep, FALSE);
            if (!ask_yes("Dateinacht", q)) { set(app, MUIA_Application_Sleep, TRUE); continue; }
            set(app, MUIA_Application_Sleep, TRUE);
        }
        if (move && Rename(src, dst)) { done++; continue; }
        if (copy_any(src, dst)) {
            if (move) delete_any(src);
            done++;
        } else {
            break;
        }
    }
    set(app, MUIA_Application_Sleep, FALSE);
    FreeVec(sel);
    refresh(0);
    refresh(1);
    {
        char m[64];
        sprintf(m, "%ld von %ld Eintraegen %s.", (long)done, (long)cnt, move ? "verschoben" : "kopiert");
        say("%s", m);
    }
}

static void do_delete(void)
{
    LONG cnt, k, done = 0, *sel = selection(source, &cnt);
    char p[PATHLEN];
    if (!sel || !cnt) { say("Nichts ausgewaehlt.", NULL); if (sel) FreeVec(sel); return; }
    if (confirm_delete) {
        char q[128];
        sprintf(q, "%ld Eintraege wirklich loeschen?", (long)cnt);
        if (!ask_yes("Loeschen", q)) { FreeVec(sel); return; }
    }
    set(app, MUIA_Application_Sleep, TRUE);
    for (k = 0; k < cnt; k++) {
        full_path(source, sel[k], p);
        if (delete_any(p)) done++;
    }
    set(app, MUIA_Application_Sleep, FALSE);
    FreeVec(sel);
    refresh(0);
    refresh(1);
    sprintf(p, "%ld Eintraege geloescht.", (long)done);
    say("%s", p);
}

static void do_rename(void)
{
    LONG cnt, k, *sel = selection(source, &cnt);
    char old[PATHLEN], nw[PATHLEN], name[108];
    if (!sel || !cnt) { say("Nichts ausgewaehlt.", NULL); if (sel) FreeVec(sel); return; }
    for (k = 0; k < cnt; k++) {
        strcpy(name, L[source].ents[sel[k]].name);
        if (!ask_string("Umbenennen", "Neuer Name:", name, sizeof(name))) break;
        full_path(source, sel[k], old);
        strcpy(nw, L[source].path_buf);
        AddPart(nw, name, PATHLEN);
        if (!Rename(old, nw)) say("Umbenennen fehlgeschlagen: %s", name);
    }
    FreeVec(sel);
    refresh(0);
    refresh(1);
}

static void do_info(void)
{
    LONG cnt, *sel = selection(source, &cnt);
    char p[PATHLEN], text[PATHLEN + 400];
    struct FileInfoBlock *fib;
    BPTR lk;
    if (!sel || !cnt) { say("Nichts ausgewaehlt.", NULL); if (sel) FreeVec(sel); return; }
    full_path(source, sel[0], p);
    fib = AllocDosObject(DOS_FIB, NULL);
    lk = Lock(p, SHARED_LOCK);
    if (fib && lk && Examine(lk, fib)) {
        char prot[9];
        LONG pr = fib->fib_Protection;
        strcpy(prot, "hsparwed");
        if (!(pr & FIBF_SCRIPT)) prot[1] = '-';
        if (!(pr & FIBF_PURE)) prot[2] = '-';
        if (!(pr & FIBF_ARCHIVE)) prot[3] = '-';
        prot[0] = '-';
        if (pr & FIBF_READ) prot[4] = '-';
        if (pr & FIBF_WRITE) prot[5] = '-';
        if (pr & FIBF_EXECUTE) prot[6] = '-';
        if (pr & FIBF_DELETE) prot[7] = '-';
        snprintf(text, sizeof(text), "\33b%s\33n\n\nTyp: %s\nGroesse: %ld Bytes\nBloecke: %ld\nRechte: %s\nDatum: %s\nKommentar: %s",
                 p, fib->fib_DirEntryType > 0 ? "Verzeichnis" : "Datei", (long)fib->fib_Size,
                 (long)fib->fib_NumBlocks, prot, L[source].ents[sel[0]].datestr, fib->fib_Comment);
        inform("Information", text);
    }
    if (lk) UnLock(lk);
    if (fib) FreeDosObject(DOS_FIB, fib);
    FreeVec(sel);
}

static LONG dir_bytes(const char *path)
{
    LONG total = 0;
    struct NameNode *names, *n;
    char *sub;
    if (!is_dir(path)) {
        BPTR lk = Lock((STRPTR)path, SHARED_LOCK);
        struct FileInfoBlock *fib = AllocDosObject(DOS_FIB, NULL);
        if (lk && fib && Examine(lk, fib)) total = fib->fib_Size;
        if (fib) FreeDosObject(DOS_FIB, fib);
        if (lk) UnLock(lk);
        return total;
    }
    names = list_names(path);
    sub = AllocVec(PATHLEN, MEMF_ANY);
    for (n = names; n && sub; n = n->next) {
        strcpy(sub, path);
        AddPart(sub, n->name, PATHLEN);
        total += dir_bytes(sub);
    }
    if (sub) FreeVec(sub);
    free_names(names);
    return total;
}

static void do_dirsize(void)
{
    LONG cnt, k, *sel = selection(source, &cnt);
    char p[PATHLEN];
    if (!sel) return;
    set(app, MUIA_Application_Sleep, TRUE);
    for (k = 0; k < cnt; k++) {
        struct VEntry *e = &L[source].ents[sel[k]];
        if (e->isdir != 1) continue;
        full_path(source, sel[k], p);
        e->size = dir_bytes(p);
        fmt_size(e->size, e->sizestr);
    }
    set(app, MUIA_Application_Sleep, FALSE);
    DoMethod(L[source].list, MUIM_List_Redraw, MUIV_List_Redraw_All);
    update_status(source);
    FreeVec(sel);
}

static void view_selected(const char *how)
{
    LONG cnt, k, *sel = selection(source, &cnt);
    char p[PATHLEN], c[PATHLEN + 80];
    if (!sel || !cnt) { say("Nichts ausgewaehlt.", NULL); if (sel) FreeVec(sel); return; }
    for (k = 0; k < cnt; k++) {
        if (L[source].ents[sel[k]].isdir) continue;
        full_path(source, sel[k], p);
        if (!strcmp(how, "hex")) {
            snprintf(c, sizeof(c), "Type \"%s\" HEX", p);
            run_cmd(c, TRUE);
        } else if (!strcmp(how, "run")) {
            snprintf(c, sizeof(c), "\"%s\"", p);
            run_cmd(c, FALSE);
        } else {
            snprintf(c, sizeof(c), "SYS:Utilities/MultiView \"%s\"", p);
            run_cmd(c, FALSE);
        }
    }
    FreeVec(sel);
}

static void select_all(LONG how)
{
    DoMethod(L[source].list, MUIM_List_Select, MUIV_List_Select_All, how, NULL);
    update_status(source);
}

static void run_command(const char *cmd, const char *arg)
{
    LONG s = source;
    if (!strcmp(cmd, "copy")) do_transfer(FALSE);
    else if (!strcmp(cmd, "move")) do_transfer(TRUE);
    else if (!strcmp(cmd, "delete")) do_delete();
    else if (!strcmp(cmd, "rename")) do_rename();
    else if (!strcmp(cmd, "makedir")) {
        char name[108] = "", p[PATHLEN];
        if (L[s].path_buf[0] && ask_string("Neues Verzeichnis", "Name:", name, sizeof(name)) && name[0]) {
            BPTR lk;
            strcpy(p, L[s].path_buf);
            AddPart(p, name, PATHLEN);
            lk = CreateDir(p);
            if (lk) UnLock(lk);
            refresh(s);
        }
    } else if (!strcmp(cmd, "duplicate")) {
        LONG cnt, k, *sel = selection(s, &cnt);
        char a[PATHLEN], b[PATHLEN];
        for (k = 0; sel && k < cnt; k++) {
            full_path(s, sel[k], a);
            snprintf(b, sizeof(b), "%s_Kopie", a);
            copy_any(a, b);
        }
        if (sel) FreeVec(sel);
        refresh(s);
    } else if (!strcmp(cmd, "all")) select_all(MUIV_List_Select_On);
    else if (!strcmp(cmd, "none")) select_all(MUIV_List_Select_Off);
    else if (!strcmp(cmd, "toggle")) select_all(MUIV_List_Select_Toggle);
    else if (!strcmp(cmd, "pattern")) {
        char pat[100] = "#?";
        LONG k;
        if (arg && *arg) strncpy(pat, arg, sizeof(pat) - 1);
        else if (!ask_string("Muster", "AmigaDOS-Muster (z. B. #?.lha):", pat, sizeof(pat))) return;
        for (k = 0; k < L[s].n; k++)
            if (wildmatch(pat, L[s].ents[k].name)) DoMethod(L[s].list, MUIM_List_Select, k, MUIV_List_Select_On, NULL);
        update_status(s);
    } else if (!strcmp(cmd, "parent")) go_parent(s);
    else if (!strcmp(cmd, "root")) go_root(s);
    else if (!strcmp(cmd, "drives")) read_dir(s, "");
    else if (!strcmp(cmd, "goto")) {
        char p[PATHLEN];
        strncpy(p, arg && *arg ? arg : L[s].path_buf, PATHLEN - 1);
        p[PATHLEN - 1] = 0;
        if (arg && *arg) read_dir(s, p);
        else if (ask_string("Gehe zu", "Pfad:", p, PATHLEN)) read_dir(s, p);
    } else if (!strcmp(cmd, "refresh")) { refresh(0); refresh(1); }
    else if (!strcmp(cmd, "swap")) {
        char a[PATHLEN], b[PATHLEN];
        strcpy(a, L[0].path_buf);
        strcpy(b, L[1].path_buf);
        read_dir(0, b);
        read_dir(1, a);
    } else if (!strcmp(cmd, "mirror")) {
        char a[PATHLEN];
        strcpy(a, L[s].path_buf);
        read_dir(1 - s, a);
    } else if (!strcmp(cmd, "dirsize")) do_dirsize();
    else if (!strcmp(cmd, "info")) do_info();
    else if (!strcmp(cmd, "read") || !strcmp(cmd, "show")) view_selected("view");
    else if (!strcmp(cmd, "hexread")) view_selected("hex");
    else if (!strcmp(cmd, "run")) view_selected("run");
    else if (!strcmp(cmd, "shell")) {
        char c[1024];
        expand(arg ? arg : "", c, sizeof(c));
        run_cmd(c, TRUE);
    } else if (!strcmp(cmd, "hidden")) {
        show_icons = !show_icons;
        refresh(0);
        refresh(1);
        say(show_icons ? "Icons (.info) sichtbar." : "Icons (.info) ausgeblendet.", NULL);
    } else if (!strcmp(cmd, "bank")) {
        curbank = (curbank + 1) % nbanks;
        rebuild_bank();
    } else if (!strcmp(cmd, "editbuttons")) edit_buttons();
    else if (!strcmp(cmd, "about")) {
        inform("Ueber Dateinacht",
               "\33c\33bDateinacht " VERSTR "\33n\n\nDer Dateimanager mit zwei Listen.\n"
               "Eine Software von Tafkardarso.\n\nAmiga-Port fuer AmigaOS 3.x (68k) und AROS.\n"
               "Unabhaengiges Projekt, nicht mit GPSoftware verbunden.\n\n"
               "github.com/dhartmann1979/VerzeichnisOpus");
    }
}

/* ------------------------------------------------------------------ */
/* Oberflaeche                                                         */
/* ------------------------------------------------------------------ */

static Object *make_lister(LONG i)
{
    struct Lister *l = &L[i];
    return VGroup,
        MUIA_Group_Spacing, 2,
        Child, HGroup,
            Child, l->badge = TextObject, TextFrame, MUIA_Background, MUII_BACKGROUND,
                MUIA_Text_Contents, (IPTR)"\33c\33bZIEL", MUIA_FixWidthTxt, (IPTR)"MQUELLEM",
                MUIA_InputMode, MUIV_InputMode_RelVerify, End,
            Child, l->path = StringObject, StringFrame, MUIA_String_MaxLen, PATHLEN - 1, MUIA_CycleChain, 1, End,
        End,
        Child, l->list = ListviewObject,
            MUIA_Listview_MultiSelect, MUIV_Listview_MultiSelect_Default,
            MUIA_Listview_DoubleClick, TRUE,
            MUIA_CycleChain, 1,
            MUIA_Listview_List, ListObject,
                InputListFrame,
                MUIA_List_Format, (IPTR)"MIW=60 BAR,P=\33r MIW=12 BAR,MIW=20",
                MUIA_List_Title, TRUE,
                MUIA_List_DisplayHook, (IPTR)&display_hook,
            End,
        End,
        Child, l->status = TextObject, TextFrame, MUIA_Background, MUII_TextBack, MUIA_Text_Contents, (IPTR)" ", End,
    End;
}

static Object *center_button(const char *label, LONG cmdidx, const char *help)
{
    Object *o = TextObject, ButtonFrame, MUIA_Background, MUII_ButtonBack, MUIA_Text_Contents, (IPTR)label,
        MUIA_Text_PreParse, (IPTR)"\33c", MUIA_InputMode, MUIV_InputMode_RelVerify, MUIA_ShortHelp, (IPTR)help, End;
    if (o) DoMethod(o, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, ID_CENTER + cmdidx);
    return o;
}

static const char *center_cmds[] = {"copy", "move", "swap", "mirror", "parent", "root", "drives", "refresh", "all", "none", NULL};
static const char *center_labels[] = {">>", "->", "<>", "=", "/", ":", "DEV", "R", "A", "N", NULL};

static struct NewMenu menu[] = {
    {NM_TITLE, "Projekt", NULL, 0, 0, NULL},
    {NM_ITEM, "Ueber...", "?", 0, 0, (APTR)ID_ABOUT},
    {NM_ITEM, NM_BARLABEL, NULL, 0, 0, NULL},
    {NM_ITEM, "Beenden", "Q", 0, 0, (APTR)ID_QUIT},
    {NM_TITLE, "Knoepfe", NULL, 0, 0, NULL},
    {NM_ITEM, "Bearbeiten...", "E", 0, 0, (APTR)ID_EDIT},
    {NM_ITEM, "Neue Bank", NULL, 0, 0, (APTR)ID_NEWBANK},
    {NM_ITEM, "Speichern", "S", 0, 0, (APTR)ID_SAVE},
    {NM_ITEM, NM_BARLABEL, NULL, 0, 0, NULL},
    {NM_ITEM, "Vorlage: Klassisch", NULL, 0, 0, (APTR)ID_TPL_CLASSIC},
    {NM_ITEM, "Vorlage: Minimal", NULL, 0, 0, (APTR)ID_TPL_MINIMAL},
    {NM_ITEM, "Vorlage: Amiga-Power", NULL, 0, 0, (APTR)ID_TPL_AMIGA},
    {NM_TITLE, "Einstellungen", NULL, 0, 0, NULL},
    {NM_ITEM, "Icons (.info) zeigen", "I", CHECKIT | MENUTOGGLE, 0, (APTR)ID_ICONS},
    {NM_ITEM, "Vor dem Loeschen fragen", NULL, CHECKIT | MENUTOGGLE | CHECKED, 0, (APTR)ID_CONFIRM},
    {NM_END, NULL, NULL, 0, 0, NULL}};

int main(int argc, char **argv)
{
    Object *center, *strip;
    BOOL running = TRUE;
    ULONG sigs = 0;
    LONG i;
    int rc = 0;

#ifndef __AROS__
    IntuitionBase = (struct IntuitionBase *)OpenLibrary("intuition.library", 37);
    UtilityBase = OpenLibrary("utility.library", 37);
#endif
    MUIMasterBase = OpenLibrary(MUIMASTER_NAME, MUIMASTER_VMIN);
    if (!MUIMasterBase) {
        PutStr("Dateinacht braucht muimaster.library (MUI 3.8 oder Zune).\n");
        rc = 20;
        goto cleanup;
    }

#ifdef __AROS__
    display_hook.h_Entry = (HOOKFUNC)display_func;
#else
    display_hook.h_Entry = (HOOKFUNC)HookEntry;
    display_hook.h_SubEntry = (HOOKFUNC)display_func;
#endif

    if (!load_config(cfgname_env) && !load_config(cfgname_arc) && /* Einstellungen von 0.4 */
        !load_config("ENVARC:VerzeichnisOpus.buttons") && !load_config("PROGDIR:Dateinacht.buttons"))
        template_classic();
    for (i = 0; i < nbanks; i++) banknames[i] = banks[i].name;
    banknames[nbanks] = NULL;
    menu[13].nm_Flags = CHECKIT | MENUTOGGLE | (show_icons ? CHECKED : 0);
    menu[14].nm_Flags = CHECKIT | MENUTOGGLE | (confirm_delete ? CHECKED : 0);

    app = ApplicationObject,
        MUIA_Application_Title, (IPTR)"Dateinacht",
        MUIA_Application_Version, (IPTR)vers,
        MUIA_Application_Copyright, (IPTR)"MIT-Lizenz",
        MUIA_Application_Author, (IPTR)"Dateinacht-Projekt",
        MUIA_Application_Description, (IPTR)"Zwei-Listen-Dateimanager",
        MUIA_Application_Base, (IPTR)"DATEINACHT",
        SubWindow, win = WindowObject,
            MUIA_Window_Title, (IPTR)"Dateinacht " VERSTR,
            MUIA_Window_ID, MAKE_ID('V', 'O', 'P', 'S'),
            MUIA_Window_Width, MUIV_Window_Width_Visible(85),
            MUIA_Window_Height, MUIV_Window_Height_Visible(80),
            MUIA_Window_Menustrip, (IPTR)MUI_MakeObject(MUIO_MenustripNM, (IPTR)menu, 0),
            WindowContents, VGroup,
                Child, HGroup,
                    Child, make_lister(0),
                    Child, center = VGroup, MUIA_Weight, 0, End,
                    Child, make_lister(1),
                End,
                Child, bankgroup_parent = VGroup, GroupFrame, MUIA_Group_Spacing, 2, End,
                Child, statusline = TextObject, TextFrame, MUIA_Background, MUII_TextBack,
                    MUIA_Text_Contents, (IPTR)"Bereit.", End,
            End,
        End,
    End;

    if (!app) {
        PutStr("Konnte die MUI-Oberflaeche nicht anlegen.\n");
        rc = 20;
        goto cleanup;
    }

    /* Mittelleiste */
    DoMethod(center, MUIM_Group_InitChange);
    DoMethod(center, OM_ADDMEMBER, (IPTR)VSpace(0));
    for (i = 0; center_cmds[i]; i++) {
        Object *b = center_button(center_labels[i], i, cmd_name(center_cmds[i]));
        if (b) DoMethod(center, OM_ADDMEMBER, (IPTR)b);
    }
    DoMethod(center, OM_ADDMEMBER, (IPTR)VSpace(0));
    DoMethod(center, MUIM_Group_ExitChange);
    (void)strip;

    rebuild_bank();

    DoMethod(win, MUIM_Notify, MUIA_Window_CloseRequest, TRUE, (IPTR)app, 2, MUIM_Application_ReturnID,
             MUIV_Application_ReturnID_Quit);
    for (i = 0; i < 2; i++) {
        DoMethod(L[i].list, MUIM_Notify, MUIA_Listview_DoubleClick, TRUE, (IPTR)app, 2, MUIM_Application_ReturnID, i ? ID_DCLICK1 : ID_DCLICK0);
        DoMethod(L[i].list, MUIM_Notify, MUIA_Listview_SelectChange, TRUE, (IPTR)app, 2, MUIM_Application_ReturnID, i ? ID_SEL1 : ID_SEL0);
        DoMethod(L[i].list, MUIM_Notify, MUIA_List_Active, MUIV_EveryTime, (IPTR)app, 2, MUIM_Application_ReturnID, i ? ID_SEL1 : ID_SEL0);
        DoMethod(L[i].path, MUIM_Notify, MUIA_String_Acknowledge, MUIV_EveryTime, (IPTR)app, 2, MUIM_Application_ReturnID, i ? ID_PATH1 : ID_PATH0);
        DoMethod(L[i].badge, MUIM_Notify, MUIA_Pressed, FALSE, (IPTR)app, 2, MUIM_Application_ReturnID, i ? ID_SEL1 : ID_SEL0);
    }

    read_dir(0, argc > 1 ? argv[1] : "SYS:");
    read_dir(1, argc > 2 ? argv[2] : "RAM:");
    set_source(0);
    set(win, MUIA_Window_Open, TRUE);

    while (running) {
        ULONG id = DoMethod(app, MUIM_Application_NewInput, (IPTR)&sigs);
        switch (id) {
        case MUIV_Application_ReturnID_Quit:
        case ID_QUIT:
            running = FALSE;
            break;
        case ID_SEL0:
        case ID_SEL1: {
            LONG i2 = id == ID_SEL1;
            if (source != i2) set_source(i2);
            update_status(i2);
            break;
        }
        case ID_DCLICK0:
        case ID_DCLICK1: {
            LONG i2 = id == ID_DCLICK1, a = -1;
            set_source(i2);
            a = (LONG)getv(L[i2].list, MUIA_List_Active);
            if (a >= 0 && a < L[i2].n) {
                struct VEntry *e = &L[i2].ents[a];
                if (e->isdir) {
                    char p[PATHLEN];
                    if (e->isdir >= 2) strcpy(p, e->name);
                    else full_path(i2, a, p);
                    read_dir(i2, p);
                } else {
                    view_selected("view");
                }
            }
            break;
        }
        case ID_PATH0:
        case ID_PATH1: {
            LONG i2 = id == ID_PATH1;
            STRPTR s = NULL;
            char p[PATHLEN];
            s = (STRPTR)getv(L[i2].path, MUIA_String_Contents);
            if (s) {
                strncpy(p, s, PATHLEN - 1);
                p[PATHLEN - 1] = 0;
                read_dir(i2, p);
            }
            break;
        }
        case ID_BANKCYCLE: {
            LONG a = 0;
            a = (LONG)getv(bankcycle, MUIA_Cycle_Active);
            if (a != curbank) { curbank = a; rebuild_bank(); }
            break;
        }
        case ID_ABOUT: run_command("about", NULL); break;
        case ID_EDIT: edit_buttons(); break;
        case ID_SAVE:
            save_config(cfgname_env);
            save_config(cfgname_arc);
            say("Knoepfe gespeichert.", NULL);
            break;
        case ID_NEWBANK: {
            char name[32] = "Neu";
            if (ask_string("Neue Bank", "Name:", name, sizeof(name)) && new_bank(name, 8)) {
                curbank = nbanks - 1;
                rebuild_bank();
            }
            break;
        }
        case ID_TPL_CLASSIC: template_classic(); curbank = 0; rebuild_bank(); break;
        case ID_TPL_MINIMAL: template_minimal(); curbank = 0; rebuild_bank(); break;
        case ID_TPL_AMIGA: template_amiga(); curbank = 0; rebuild_bank(); break;
        case ID_ICONS: run_command("hidden", NULL); break;
        case ID_CONFIRM: confirm_delete = !confirm_delete; break;
        default:
            if (id >= ID_BTN && id < ID_BTN + MAX_BTN) {
                struct Btn *b = &banks[curbank].b[id - ID_BTN];
                if (id - ID_BTN < banks[curbank].n) run_command(b->cmd, b->arg);
            } else if (id >= ID_CENTER && id < ID_CENTER + 20) {
                run_command(center_cmds[id - ID_CENTER], NULL);
            }
            break;
        }
        if (running && sigs) {
            sigs = Wait(sigs | SIGBREAKF_CTRL_C);
            if (sigs & SIGBREAKF_CTRL_C) break;
        }
    }

    set(win, MUIA_Window_Open, FALSE);
    MUI_DisposeObject(app);
    for (i = 0; i < 2; i++)
        if (L[i].ents) FreeVec(L[i].ents);

cleanup:
    if (MUIMasterBase) CloseLibrary(MUIMasterBase);
#ifndef __AROS__
    if (UtilityBase) CloseLibrary(UtilityBase);
    if (IntuitionBase) CloseLibrary((struct Library *)IntuitionBase);
#endif
    return rc;
}
