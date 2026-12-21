pragma Singleton
import QtQuick

QtObject {
    id: root

    enum Mode {
        Light,
        Dark
    }

    property bool committed: true
    property string scheme: "dynamic"
    property string flavour: "default"
    property int mode: Colours.Dark
    property var schemes: []

    property QtObject palette: QtObject {
        property color primaryPaletteKeyColour: "#7EA6E0"
        property color secondaryPaletteKeyColour: "#8794A8"
        property color tertiaryPaletteKeyColour: "#B48EAC"
        property color neutralPaletteKeyColour: "#747880"
        property color neutralVariantPaletteKeyColour: "#737A86"
        property color errorPaletteKeyColour: "#DE6E7A"
        property color background: "#0E1218"
        property color onBackground: "#E3E8F0"
        property color surface: "#121720"
        property color surfaceDim: "#0D1117"
        property color surfaceBright: "#2A3240"
        property color surfaceContainerLowest: "#090C11"
        property color surfaceContainerLow: "#151B25"
        property color surfaceContainer: "#1A222E"
        property color surfaceContainerHigh: "#222B39"
        property color surfaceContainerHighest: "#2C3748"
        property color onSurface: "#E3E8F0"
        property color onSurfaceVariant: "#B2BDCE"
        property color outline: "#7E8B9E"
        property color outlineVariant: "#3B4657"
        property color inverseSurface: "#E3E8F0"
        property color inverseOnSurface: "#232A35"
        property color primary: "#A7C8FF"
        property color onPrimary: "#0D305F"
        property color primaryContainer: "#1D4478"
        property color onPrimaryContainer: "#D5E4FF"
        property color primaryFixed: "#D5E4FF"
        property color primaryFixedDim: "#A7C8FF"
        property color onPrimaryFixed: "#001C3B"
        property color onPrimaryFixedVariant: "#1D4478"
        property color inversePrimary: "#3D66A1"
        property color secondary: "#B9C8DF"
        property color onSecondary: "#243143"
        property color secondaryContainer: "#3A485B"
        property color onSecondaryContainer: "#D6E3F7"
        property color secondaryFixed: "#D6E3F7"
        property color secondaryFixedDim: "#B9C8DF"
        property color onSecondaryFixed: "#0F1D2E"
        property color onSecondaryFixedVariant: "#3A485B"
        property color tertiary: "#DCB7D8"
        property color onTertiary: "#3F243E"
        property color tertiaryContainer: "#573B55"
        property color onTertiaryContainer: "#FAD7F6"
        property color tertiaryFixed: "#FAD7F6"
        property color tertiaryFixedDim: "#DCB7D8"
        property color onTertiaryFixed: "#291028"
        property color onTertiaryFixedVariant: "#573B55"
        property color error: "#FFB4AB"
        property color onError: "#690005"
        property color errorContainer: "#93000A"
        property color onErrorContainer: "#FFDAD6"
        property color success: "#8CD6A8"
        property color onSuccess: "#0B3A21"
        property color successContainer: "#1F5234"
        property color onSuccessContainer: "#B7F1CA"
        property color term0: "#1A2029"
        property color term1: "#F38BA8"
        property color term2: "#A6E3A1"
        property color term3: "#F9E2AF"
        property color term4: "#89B4FA"
        property color term5: "#CBA6F7"
        property color term6: "#94E2D5"
        property color term7: "#BAC2DE"
        property color term8: "#585B70"
        property color term9: "#F38BA8"
        property color term10: "#A6E3A1"
        property color term11: "#F9E2AF"
        property color term12: "#89B4FA"
        property color term13: "#CBA6F7"
        property color term14: "#94E2D5"
        property color term15: "#CDD6F4"
    }

    property QtObject tPalette: QtObject {
        property color primaryPaletteKeyColour: "#7EA6E0"
        property color secondaryPaletteKeyColour: "#8794A8"
        property color tertiaryPaletteKeyColour: "#B48EAC"
        property color neutralPaletteKeyColour: "#747880"
        property color neutralVariantPaletteKeyColour: "#737A86"
        property color errorPaletteKeyColour: "#DE6E7A"
        property color background: Qt.alpha("#0E1218", 0.88)
        property color onBackground: "#E3E8F0"
        property color surface: Qt.alpha("#121720", 0.88)
        property color surfaceDim: Qt.alpha("#0D1117", 0.88)
        property color surfaceBright: Qt.alpha("#2A3240", 0.88)
        property color surfaceContainerLowest: "#090C11"
        property color surfaceContainerLow: "#151B25"
        property color surfaceContainer: "#1A222E"
        property color surfaceContainerHigh: "#222B39"
        property color surfaceContainerHighest: "#2C3748"
        property color onSurface: "#E3E8F0"
        property color onSurfaceVariant: "#B2BDCE"
        property color outline: "#7E8B9E"
        property color outlineVariant: "#3B4657"
        property color inverseSurface: Qt.alpha("#E3E8F0", 0.88)
        property color inverseOnSurface: "#232A35"
        property color primary: "#A7C8FF"
        property color onPrimary: "#0D305F"
        property color primaryContainer: "#1D4478"
        property color onPrimaryContainer: "#D5E4FF"
        property color primaryFixed: "#D5E4FF"
        property color primaryFixedDim: "#A7C8FF"
        property color onPrimaryFixed: "#001C3B"
        property color onPrimaryFixedVariant: "#1D4478"
        property color inversePrimary: "#3D66A1"
        property color secondary: "#B9C8DF"
        property color onSecondary: "#243143"
        property color secondaryContainer: "#3A485B"
        property color onSecondaryContainer: "#D6E3F7"
        property color secondaryFixed: "#D6E3F7"
        property color secondaryFixedDim: "#B9C8DF"
        property color onSecondaryFixed: "#0F1D2E"
        property color onSecondaryFixedVariant: "#3A485B"
        property color tertiary: "#DCB7D8"
        property color onTertiary: "#3F243E"
        property color tertiaryContainer: "#573B55"
        property color onTertiaryContainer: "#FAD7F6"
        property color tertiaryFixed: "#FAD7F6"
        property color tertiaryFixedDim: "#DCB7D8"
        property color onTertiaryFixed: "#291028"
        property color onTertiaryFixedVariant: "#573B55"
        property color error: "#FFB4AB"
        property color onError: "#690005"
        property color errorContainer: "#93000A"
        property color onErrorContainer: "#FFDAD6"
        property color success: "#8CD6A8"
        property color onSuccess: "#0B3A21"
        property color successContainer: "#1F5234"
        property color onSuccessContainer: "#B7F1CA"
        property color term0: "#1A2029"
        property color term1: "#F38BA8"
        property color term2: "#A6E3A1"
        property color term3: "#F9E2AF"
        property color term4: "#89B4FA"
        property color term5: "#CBA6F7"
        property color term6: "#94E2D5"
        property color term7: "#BAC2DE"
        property color term8: "#585B70"
        property color term9: "#F38BA8"
        property color term10: "#A6E3A1"
        property color term11: "#F9E2AF"
        property color term12: "#89B4FA"
        property color term13: "#CBA6F7"
        property color term14: "#94E2D5"
        property color term15: "#CDD6F4"
    }

    function layer(colour, layerIdx) {
        const a = Math.max(0.0, Math.min(1.0, 0.08 * (layerIdx === undefined ? 1 : layerIdx)));
        return Qt.rgba(
            Math.min(1.0, colour.r + a * 0.25),
            Math.min(1.0, colour.g + a * 0.25),
            Math.min(1.0, colour.b + a * 0.25),
            colour.a
        );
    }

    function _layer(colour, layerIdx) {
        return layer(colour, layerIdx);
    }

    function commit() { committed = true; }
    function reset() { committed = true; }
    function setScheme(s, f, doCommit) {
        scheme = s;
        flavour = f || "default";
        committed = doCommit !== false;
        setPreset(s);
    }

    function setPreset(name) {
        const presets = {
            "caelestia": {
                bg: "#0E1218", surf: "#121720", cont: "#1A222E", contHi: "#222B39",
                pri: "#A7C8FF", priCont: "#1D4478", sec: "#B9C8DF", ter: "#DCB7D8",
                onSurf: "#E3E8F0", onVar: "#B2BDCE", out: "#3B4657", suc: "#8CD6A8"
            },
            "catppuccin": {
                bg: "#11111B", surf: "#181825", cont: "#1E1E2E", contHi: "#313244",
                pri: "#CBA6F7", priCont: "#453363", sec: "#89B4FA", ter: "#F5C2E7",
                onSurf: "#CDD6F4", onVar: "#A6ADC8", out: "#45475A", suc: "#A6E3A1"
            },
            "rosepine": {
                bg: "#191724", surf: "#1F1D2E", cont: "#26233A", contHi: "#312E4A",
                pri: "#EBBCBA", priCont: "#5A3B42", sec: "#9CCFD8", ter: "#C4A7E7",
                onSurf: "#E0DEF4", onVar: "#908CAA", out: "#403D52", suc: "#31748F"
            },
            "gruvbox": {
                bg: "#1D2021", surf: "#282828", cont: "#32302F", contHi: "#3C3836",
                pri: "#FE8019", priCont: "#5C3A1E", sec: "#FABD2F", ter: "#B8BB26",
                onSurf: "#EBDBB2", onVar: "#BDAE93", out: "#504945", suc: "#B8BB26"
            }
        };
        const p = presets[name] || presets["caelestia"];
        scheme = presets[name] ? name : "caelestia";

        palette.background = p.bg;
        palette.surface = p.surf;
        palette.surfaceContainer = p.cont;
        palette.surfaceContainerHigh = p.contHi;
        palette.primary = p.pri;
        palette.primaryContainer = p.priCont;
        palette.secondary = p.sec;
        palette.tertiary = p.ter;
        palette.onSurface = p.onSurf;
        palette.onSurfaceVariant = p.onVar;
        palette.outlineVariant = p.out;
        palette.success = p.suc;

        tPalette.background = Qt.alpha(p.bg, 0.88);
        tPalette.surface = Qt.alpha(p.surf, 0.86);
        tPalette.surfaceContainer = p.cont;
        tPalette.surfaceContainerHigh = p.contHi;
        tPalette.primary = p.pri;
        tPalette.primaryContainer = p.priCont;
        tPalette.secondary = p.sec;
        tPalette.tertiary = p.ter;
        tPalette.onSurface = p.onSurf;
        tPalette.onSurfaceVariant = p.onVar;
        tPalette.outlineVariant = p.out;
        tPalette.success = p.suc;
    }
    function setFlavour(f, doCommit) { flavour = f; committed = doCommit !== false; }
    function setMode(m, doCommit) { mode = m; committed = doCommit !== false; }

    function oklch(l, c, h) {
        return Qt.hsla(((h % 360) + 360) % 360 / 360.0, Math.min(1.0, c * 2.5), Math.max(0.0, Math.min(1.0, l)), 1.0);
    }

    function toOklch(colour) {
        return Qt.vector3d(colour.hslLightness, colour.hslSaturation * 0.4, colour.hslHue * 360.0);
    }

    function maxChroma(l, h) {
        return 0.32;
    }
}
