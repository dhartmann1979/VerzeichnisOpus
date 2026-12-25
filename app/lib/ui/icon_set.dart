// Das Icon-Set von Dateinacht im Tafkardarso-Design: kantige Striche auf
// einem 24er-Raster und je eine halb durchsichtige Fläche.
// tools/iconset.py macht daraus die SVG-Dateien und die Übersicht.
library;

/// Name → (Striche, Fläche, deutsche Bezeichnung)
const iconSet = <String, (String, String, String)>{
  'folder': (
    'M3 5h7l2.500 3H21v10l-2 2H3z M3 11h18',
    'M3 11h18v7l-2 2H3z',
    'Ordner',
  ),
  'folder-new': (
    'M3 5h7l2.500 3H21v10l-2 2H3z M12 11v6 M9 14h6',
    'M3 5h7l2.500 3H21v10l-2 2H3z',
    'Neuer Ordner',
  ),
  'file': ('M5 3h9l5 5v13H7l-2-2z M14 3v5h5', 'M5 3h9l5 5v13H7l-2-2z', 'Datei'),
  'text': (
    'M5 3h9l5 5v13H7l-2-2z M8.500 9h3 M8.500 13h7 M8.500 17h7',
    'M5 3h9l5 5v13H7l-2-2z',
    'Dokument',
  ),
  'image': (
    'M3 4h18v14l-2 2H3z M3 17l5-6 4 4 3-3 6 5 M15 8h2',
    'M3 17l5-6 4 4 3-3 6 5v1l-2 2H3z',
    'Bild',
  ),
  'music': (
    'M9 18V5l11-2v13 M9 8.500l11-2 M4 16h5v3l-2 2H4z M15 14h5v3l-2 2h-3z',
    'M4 16h5v3l-2 2H4z M15 14h5v3l-2 2h-3z',
    'Musik',
  ),
  'film': (
    'M3 4h18v14l-2 2H3z M7.500 4v16 M16.500 4v16 M3 9h4.500 M3 15h4.500 M16.500 9H21 M16.500 15H21',
    'M7.500 4h9v16h-9z',
    'Video',
  ),
  'archive': (
    'M3 4h18v5H3z M4.500 9v11h13l2-2V9 M9.500 13h5',
    'M4.500 9h15v9l-2 2h-13z',
    'Archiv',
  ),
  'code': (
    'M8 6l-5 6 5 6 M16 6l5 6-5 6 M13.500 4l-3 16',
    'M8 6l-5 6 5 6z M16 6l5 6-5 6z',
    'Quelltext',
  ),
  'drive': (
    'M6 4h12l3 9v5l-2 2H3v-7z M3 13h18 M15.500 16.500h2',
    'M3 13h18v5l-2 2H3z',
    'Laufwerk',
  ),
  'disc': (
    'M8 3h8l5 5v8l-5 5H8l-5-5V8z M10.500 9h3l1.500 1.500v3L13.500 15h-3L9 13.500v-3z',
    'M8 3h8l5 5v8l-5 5H8l-5-5V8z',
    'CD / DVD',
  ),
  'phone': (
    'M6.500 2.500h11v17l-2 2h-9z M6.500 17h11 M11 5h2',
    'M6.500 2.500h11V17h-11z',
    'Handy',
  ),
  'camera': (
    'M3 7h4.500l2-3h5l2 3H21v11l-2 2H3z M10.500 9.500h3L16 12v2.500L13.500 17h-3L8 14.500V12z',
    'M10.500 9.500h3L16 12v2.500L13.500 17h-3L8 14.500V12z',
    'Kamera',
  ),
  'network': (
    'M9 3h6v5H9z M3 16h6v5H3z M15 16h6v5h-6z M12 8v4 M6 16v-4h12v4',
    'M9 3h6v5H9z M3 16h6v5H3z M15 16h6v5h-6z',
    'Netzwerk',
  ),
  'server': (
    'M4 3h16v7H4z M4 13h16v6l-2 2H4z M7 6.500h2 M7 17h2 M12 6.500h5 M12 17h4',
    'M4 3h16v7H4z M4 13h16v6l-2 2H4z',
    'NAS',
  ),
  'cloud': (
    'M7 19l-4-3v-3.500l3-2.500 1.500-4L11 4h4l3 4v2.500l3 2.500v3l-3 3z',
    'M7 19l-4-3v-3.500l3-2.500 1.500-4L11 4h4l3 4v2.500l3 2.500v3l-3 3z',
    'Cloud',
  ),
  'link': (
    'M10 7H6l-3 3v4l3 3h4 M14 7h4l3 3v4l-3 3h-4 M8 12h8',
    'M10 7H6l-3 3v4l3 3h4z M14 7h4l3 3v4l-3 3h-4z',
    'Verbinden',
  ),
  'search': (
    'M7.500 3h5L17 7.500v5L12.500 17h-5L3 12.500v-5z M15 15l6 6',
    'M7.500 3h5L17 7.500v5L12.500 17h-5L3 12.500v-5z',
    'Suchen',
  ),
  'copy': (
    'M8 7h12v12l-2 2H8z M16 7V3H4v13h4',
    'M8 7h12v12l-2 2H8z',
    'Kopieren',
  ),
  'cut': (
    'M6 3l11 13 M18 3L7 16 M4 16h4v3l-2 2H4z M16 16h4v5h-2l-2-2z',
    'M4 16h4v3l-2 2H4z M16 16h4v5h-2l-2-2z',
    'Ausschneiden',
  ),
  'paste': (
    'M8 5H4.500v16h13l2-2V5H16 M8 3h8v4.500H8z M8.500 12h7 M8.500 16h5',
    'M4.500 5h15v14l-2 2h-13z',
    'Einfügen',
  ),
  'eye': (
    'M2.500 12L7 6.500h10L21.500 12 17 17.500H7z M10.500 9.500h3L15 12l-1.500 2.500h-3L9 12z',
    'M2.500 12L7 6.500h10L21.500 12 17 17.500H7z',
    'Anzeigen',
  ),
  'terminal': (
    'M3 4h18v14l-2 2H3z M7 8.500l3.500 3.500L7 15.500 M12.500 16H17',
    'M3 4h18v14l-2 2H3z',
    'Terminal',
  ),
  'split': (
    'M3 4h7.500v16H5l-2-2z M13.500 4H21v14l-2 2h-5.500z M5.500 8h2.500 M16 8h2.500',
    'M13.500 4H21v14l-2 2h-5.500z',
    'Zwei Fenster',
  ),
  'list': (
    'M3 5h3v3H3z M3 11h3v3H3z M3 17h3v3H3z M9 6.500h12 M9 12.500h12 M9 18.500h9',
    'M3 5h3v3H3z M3 11h3v3H3z M3 17h3v3H3z',
    'Liste',
  ),
  'sort': ('M4 6h16 M4 12h11 M4 18h6', 'M4 6h16l-10 12H4z', 'Sortieren'),
  'eject': ('M12 4l8 10H4z M4 19h16', 'M12 4l8 10H4z', 'Auswerfen'),
  'tab': ('M3 20V5h8l2 4h8v9l-2 2z M15 5h5', 'M3 9h18v9l-2 2H3z', 'Tab'),
  'display': (
    'M3 4.500h18v10l-2 2H3z M12 16.500v4 M7.500 20.500h9',
    'M3 4.500h18v10l-2 2H3z',
    'Schreibtisch',
  ),
  'home': (
    'M3 11.500L12 3.500l9 8 M5.500 10v10.500h13V10 M10 20.500V14.500l1.500-1.500h1l1.500 1.500v6',
    'M5.500 10L12 4.500l6.500 5.500v10.500H14V14.500L12.500 13h-1L10 14.500v6H5.500z',
    'Persönlich',
  ),
  'download': (
    'M12 3v11 M7 10l5 5 5-5 M3.500 15v3.500L5.500 20.500h13l2-2V15',
    'M3.500 15v3.500L5.500 20.500h13l2-2V15l-5 2h-7z',
    'Downloads',
  ),
  'trash': (
    'M4 6.500h16 M9 6.500V3.500h6v3 M6 6.500l1 14.500h10l1-14.500 M10 10.500v6.500 M14 10.500v6.500',
    'M6 6.500l1 14.500h10l1-14.500z',
    'Papierkorb',
  ),
  'clock': (
    'M8 3h8l5 5v8l-5 5H8l-5-5V8z M12 7v5.500l4 2.500',
    'M12 12.500V3h4l5 5v8z',
    'Zuletzt',
  ),
  'bookmark': (
    'M6 3h12v18l-6-5-6 5z M9.500 8h5',
    'M6 3h12v18l-6-5-6 5z',
    'Lesezeichen',
  ),
  'pen': (
    'M4 20l1-5L16 4l4 4L9 19z M13 7l4 4',
    'M4 20l1-5 4 4z M13 7l3-3 4 4-3 3z',
    'Umbenennen',
  ),
  'refresh': (
    'M20 11l-3-5.500H8L4 11 M4 13l3 5.500h9L20 13 M20 5v6h-6 M4 19v-6h6',
    'M20 5v6h-6z M4 19v-6h6z',
    'Neu laden',
  ),
  'gear': (
    'M9.800 3h4.400l.8 2.800 2.700-.9 2.200 3.800L18 11v2l1.900 2.300-2.200 3.800-2.700-.9-.8 2.800H9.800L9 18.200l-2.700.9-2.200-3.800L6 13v-2L4.100 8.700l2.200-3.800 2.700.9z M10.500 9h3l1.500 1.500v3L13.500 15h-3L9 13.500v-3z',
    'M9.800 3h4.400l.8 2.800 2.700-.9 2.200 3.800L18 11v2l1.900 2.300-2.200 3.800-2.700-.9-.8 2.800H9.800L9 18.200l-2.700.9-2.200-3.800L6 13v-2L4.100 8.700l2.200-3.800 2.700.9z',
    'Einstellungen',
  ),
  'grid': (
    'M3.500 3.500h7v7h-5l-2-2z M13.500 3.500h7v5l-2 2h-5z M3.500 13.500h7v7h-5l-2-2z M13.500 13.500h7v5l-2 2h-5z',
    'M3.500 3.500h7v7h-5l-2-2z M13.500 13.500h7v5l-2 2h-5z',
    'Kacheln',
  ),
  'lock': (
    'M5.500 11h13v8l-2 2h-11z M8 11V7l2.500-3h3L16 7v4 M12 14.500V18',
    'M5.500 11h13v8l-2 2h-11z',
    'Gesperrt',
  ),
  'info': (
    'M8 3h8l5 5v8l-5 5H8l-5-5V8z M12 11v6 M12 7v2',
    'M8 3h8l5 5v8l-5 5H8l-5-5V8z',
    'Info',
  ),
  'usb': (
    'M7 9h10v10l-2 2.500H9L7 19z M9 9V3h6v6 M11 5.500h2 M12 13v4',
    'M7 9h10v10l-2 2.500H9L7 19z',
    'USB-Stick',
  ),
  'back': ('M20 12H5 M11 5l-7 7 7 7', '', 'Zurück'),
  'forward': ('M4 12h15 M13 5l7 7-7 7', '', 'Vor'),
  'up': ('M12 20V5 M5 11l7-7 7 7', '', 'Aufwärts'),
  'down': ('M12 4v15 M5 13l7 7 7-7', '', 'Abwärts'),
  'chevron-right': ('M9 5l7 7-7 7', '', 'Weiter'),
  'chevron-down': ('M5 9l7 7 7-7', '', 'Aufklappen'),
  'close': ('M5 5l14 14 M19 5L5 19', '', 'Schließen'),
  'check': ('M4 12.500l5.500 5.500L20 6.500', '', 'Fertig'),
  'plus': ('M12 4v16 M4 12h16', '', 'Neu'),
  'minus': ('M4 12h16', '', 'Weniger'),
  'menu': ('M3 6h18 M3 12h18 M3 18h18', '', 'Menü'),
  'more': (
    'M11 4h2v2h-2z M11 11h2v2h-2z M11 18h2v2h-2z',
    'M11 4h2v2h-2z M11 11h2v2h-2z M11 18h2v2h-2z',
    'Mehr',
  ),
  'maximize': ('M5 5h14v12l-2 2H5z', '', 'Maximieren'),
  'sidebar': (
    'M3 4h18v14l-2 2H3z M9 4v16 M5.500 8H7 M5.500 12H7',
    'M3 4h6v16H3z',
    'Seitenleiste',
  ),
  'folder-open': (
    'M3 19V5h7l2.500 3H19v4 M3 19l4-7h14.500l-4 8H3z',
    'M3 19l4-7h14.500l-4 8H3z',
    'Öffnen',
  ),
  'folder-shared': (
    'M3 5h7l2.500 3H21v10l-2 2H3z M10.500 11h3v3h-3z M8 18l1.500-2.500h5L16 18',
    'M10.500 11h3v3h-3z M8 18l1.500-2.500h5L16 18z',
    'Freigabe',
  ),
  'folder-link': (
    'M3 5h7l2.500 3H21v10l-2 2H3z M8 14h7 M12 11l3 3-3 3',
    'M3 5h7l2.500 3H21v10l-2 2H3z',
    'Verknüpfung',
  ),
  'zip': (
    'M5 3h9l5 5v13H7l-2-2z M10 3v3h2v3h-2v3h2v3 M9.500 15h3v3h-3z',
    'M5 3h9l5 5v13H7l-2-2z',
    'ZIP',
  ),
  'unzip': (
    'M3 4h18v5H3z M4.500 9v11h13l2-2V9 M12 18v-6 M9 14.500l3-3 3 3',
    'M4.500 9h15v9l-2 2h-13z',
    'Entpacken',
  ),
  'pdf': (
    'M5 3h9l5 5v13H7l-2-2z M8.500 17v-6h3l1.500 1.500-1.500 1.500h-3 M15 11v6',
    'M5 3h9l5 5v13H7l-2-2z',
    'PDF',
  ),
  'table': (
    'M3 4h18v14l-2 2H3z M3 9h18 M3 14.500h18 M9 4v16',
    'M3 4h18v5H3z',
    'Tabelle',
  ),
  'slides': (
    'M2.500 4h19 M4 4v11h14l2-2V4 M12 15v3 M8 21l4-3 4 3 M8 11l3-3 2 2 3-3',
    'M4 4h16v9l-2 2H4z',
    'Präsentation',
  ),
  'font': ('M4 20L11 4h2l7 16 M7 14h10', 'M7 14l5-11 5 11z', 'Schrift'),
  'app': (
    'M4 4h16v13l-3 3H4z M4 8.500h16 M8.500 12l3 3 4-4',
    'M4 4h16v4.500H4z',
    'Programm',
  ),
  'tv': ('M3 5h18v11l-2 2H3z M8 21h8', 'M3 5h18v11l-2 2H3z', 'Medien'),
  'laptop': (
    'M5 4h14v11H5z M2 19h20 M2 19l3-4h14l3 4',
    'M5 4h14v11H5z',
    'Notebook',
  ),
  'printer': (
    'M7 8V3h10v5 M3 8h18v7l-2 2h-2 M7 17H5l-2-2V8 M7 13h10v8H7z',
    'M3 8h18v5H3z',
    'Drucker',
  ),
  'router': (
    'M3 13h18v5l-2 2H3z M7 16.500h2 M12 16.500h1.500 M17 13V5 M7 13V5',
    'M3 13h18v5l-2 2H3z',
    'Router',
  ),
  'shield': (
    'M12 3l8 3v7l-3 4.500-5 3.500-5-3.500L4 13V6z M8.500 11.500l2.500 2.500 4.500-4.500',
    'M12 3l8 3v7l-3 4.500-5 3.500-5-3.500L4 13V6z',
    'Domäne',
  ),
  'user': (
    'M9.500 3h5L17 5.500v4L14.500 12h-5L7 9.500v-4z M4 21v-3l3-3h10l3 3v3',
    'M4 21v-3l3-3h10l3 3v3z',
    'Konto',
  ),
  'logout': (
    'M13 3H4v18h9 M9 12h11 M16 8l4.500 4L16 16',
    'M4 3h9v18H4z',
    'Abmelden',
  ),
  'key': (
    'M5.500 9h5L13 11.500v3L10.500 17h-5L3 14.500v-3z M13 13h8v4 M17 13v3',
    'M5.500 9h5L13 11.500v3L10.500 17h-5L3 14.500v-3z',
    'Schlüssel',
  ),
  'eye-off': (
    'M2.500 12L7 6.500h10L21.500 12 17 17.500H7z M4 20L20 4',
    'M2.500 12L7 6.500h10L21.500 12 17 17.500H7z',
    'Verborgen',
  ),
  'open-new': (
    'M13 4h7v7 M20 4l-9 9 M9 5H4v15h13l2-2v-3',
    'M4 5h5l10 10v3l-2 2H4z',
    'Neues Fenster',
  ),
  'select-all': (
    'M3 7V3h4 M17 3h4v4 M21 17v4h-4 M7 21H3v-4 M8 8h8v8H8z',
    'M8 8h8v8H8z',
    'Alles wählen',
  ),
  'bookmark-add': (
    'M6 3h12v18l-6-5-6 5z M12 6.500v6 M9 9.500h6',
    'M6 3h12v18l-6-5-6 5z',
    'Merken',
  ),
  'bookmark-remove': (
    'M6 3h12v18l-6-5-6 5z M9 9.500h6',
    'M6 3h12v18l-6-5-6 5z',
    'Vergessen',
  ),
  'keyboard': (
    'M4 6h17v10l-2 2H3V7z M6 10h2 M10 10h2 M14 10h2 M17.500 10h1.500 M7 14h9',
    'M4 6h17v10l-2 2H3V7z',
    'Tastatur',
  ),
  'scan': (
    'M3 10.500L8 6h8l5 4.500 M6.500 14L9.500 11h5l3 3 M10.500 16h3v3h-3z',
    'M10.500 16h3v3h-3z',
    'Scannen',
  ),
  'sliders': (
    'M3 7h8 M16 7h5 M3 17h4 M12 17h9 M11 4h5v6h-5z M7 14h5v6H7z',
    'M11 4h5v6h-5z M7 14h5v6H7z',
    'Anpassen',
  ),
  'buttons': (
    'M3 5h8v5H3z M13 5h8v3l-2 2h-6z M3 14h8v5H5l-2-2z M13 14h8v3l-2 2h-6z',
    'M3 5h8v5H3z M13 14h8v3l-2 2h-6z',
    'QuickButtons',
  ),
  'sync': (
    'M20 11l-3-5.500H8L4 11 M4 13l3 5.500h9L20 13 M20 5v6h-6 M4 19v-6h6',
    'M20 5v6h-6z M4 19v-6h6z',
    'Abgleich',
  ),
  'domain': (
    'M4 21V4h9v17 M13 9h7v12 M2.500 21h19 M7 8h3 M7 12h3 M7 16h3 M16 13h1.500 M16 17h1.500',
    'M4 4h9v17H4z',
    'Arbeitsgruppe',
  ),
  'star': (
    'M12 3l2.500 6.500L21 12l-6.500 2.500L12 21l-2.500-6.500L3 12l6.500-2.500z',
    'M12 3l2.500 6.500L21 12l-6.500 2.500L12 21l-2.500-6.500L3 12l6.500-2.500z',
    'Favorit',
  ),
};
