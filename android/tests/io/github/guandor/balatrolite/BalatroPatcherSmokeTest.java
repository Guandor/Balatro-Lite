package io.github.guandor.balatrolite;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/** Host-JVM smoke test for a locally owned Balatro.exe or Balatro.love. */
public final class BalatroPatcherSmokeTest {
    private BalatroPatcherSmokeTest() {}

    public static void main(String[] args) throws Exception {
        if (args.length != 7) {
            throw new IllegalArgumentException(
                "Expected: Balatro.exe|Balatro.love small_screen.lua options.lua controls.lua perf.lua " +
                "Nunito-Black.ttf output-directory"
            );
        }

        File outputDirectory = new File(args[6]);
        if (!outputDirectory.isDirectory() && !outputDirectory.mkdirs()) {
            throw new IllegalStateException("Could not create test output directory");
        }
        File source = new File(outputDirectory, "source.love");
        File patched = new File(outputDirectory, "patched.love");
        File original = new File(outputDirectory, "patched-original.love");
        File smallStock = new File(outputDirectory, "patched-small-stock.love");
        File originalOptimized = new File(outputDirectory, "patched-original-optimized.love");
        byte[] smallScreen = Files.readAllBytes(new File(args[1]).toPath());
        byte[] options = Files.readAllBytes(new File(args[2]).toPath());
        byte[] device = Files.readAllBytes(new File(args[3]).toPath());
        byte[] performance = Files.readAllBytes(new File(args[4]).toPath());
        byte[] font = Files.readAllBytes(new File(args[5]).toPath());

        BalatroPatcher.normalizeGameArchive(new File(args[0]), source);
        BalatroPatcher.patchGame(
            source,
            patched,
            smallScreen,
            options,
            device,
            performance,
            font,
            true,
            true,
            System.out::println
        );

        try (ZipFile archive = new ZipFile(patched)) {
            checkSharedOptimizations(archive);
            String main = read(archive, "main.lua");
            int previous = -1;
            for (String module : new String[]{"options", "controls", "android_config", "small_screen", "perf"}) {
                String path = "balatro_lite/" + module;
                require(archive.getEntry(path + ".lua") != null, path + " missing");
                int position = main.indexOf("require \"" + path + "\"");
                require(position > previous, path + " not loaded in the expected order");
                previous = position;
            }
            require(read(archive, "balatro_lite/android_config.lua").contains(
                "G.BALATRO_LITE_PERF_OPTIMIZATIONS = true"), "performance setting missing");
            require(archive.getEntry("resources/fonts/m6x11plus.ttf") != null, "font missing");
            require(read(archive, "globals.lua").contains("crt = 0,"),
                "performance-on defaults missing");
            require(main.contains("G.FPS_CAP = G.FPS_CAP or 500"),
                "main.lua should leave the frame cap to perf.lua");
            require(read(archive, "conf.lua").contains("t.externalstorage = true"),
                "Android external save storage is not enabled");
        }

        BalatroPatcher.patchGame(
            source,
            original,
            smallScreen,
            options,
            device,
            performance,
            font,
            false,
            false,
            System.out::println
        );
        try (ZipFile archive = new ZipFile(original)) {
            checkSharedOptimizations(archive);
            require(archive.getEntry("balatro_lite/small_screen.lua") == null,
                "original layout unexpectedly contains the small-screen module");
            require(read(archive, "balatro_lite/android_config.lua").contains("false"),
                "performance-off setting missing");
            require(!read(archive, "main.lua").contains("balatro_lite/small_screen"),
                "original layout unexpectedly requires the small-screen module");
            require(read(archive, "resources/shaders/background.fs").contains("i < 5; i++"),
                "performance-off build unexpectedly trimmed the background shader");
            require(read(archive, "globals.lua").contains("crt = 70,"),
                "performance-off build unexpectedly changed graphics defaults");
            require(read(archive, "main.lua").contains("G.FPS_CAP = G.FPS_CAP or 500"),
                "performance-off build unexpectedly forced a frame cap");
        }

        BalatroPatcher.patchGame(
            source, smallStock, smallScreen, options, device, performance, font,
            true, false, System.out::println
        );
        try (ZipFile archive = new ZipFile(smallStock)) {
            checkSharedOptimizations(archive);
            require(archive.getEntry("balatro_lite/small_screen.lua") != null,
                "small/performance-off layout missing");
            require(read(archive, "balatro_lite/android_config.lua").contains("false"),
                "small/performance-off setting missing");
            require(read(archive, "globals.lua").contains("crt = 70,"),
                "small layout incorrectly enabled performance defaults");
            require(read(archive, "globals.lua").contains("self.F_HIDE_BG = false"),
                "small layout incorrectly forced background hiding");
            require(read(archive, "resources/shaders/background.fs").contains("i < 5; i++"),
                "small/performance-off build unexpectedly trimmed the shader");
        }

        BalatroPatcher.patchGame(
            source, originalOptimized, smallScreen, options, device, performance, font,
            false, true, System.out::println
        );
        try (ZipFile archive = new ZipFile(originalOptimized)) {
            checkSharedOptimizations(archive);
            require(archive.getEntry("balatro_lite/small_screen.lua") == null,
                "original/performance-on build contains the small-screen module");
            require(read(archive, "balatro_lite/android_config.lua").contains("true"),
                "original/performance-on setting missing");
            require(read(archive, "globals.lua").contains("crt = 0,"),
                "original/performance-on defaults missing");
            require(read(archive, "resources/shaders/background.fs").contains("i < 2; i++"),
                "original/performance-on build did not trim the shader");
        }
        System.out.println(
            "All four layout/performance combinations verified."
        );
    }

    private static void checkSharedOptimizations(ZipFile archive) throws Exception {
        String cards = read(archive, "card.lua");
        require(!cards.contains("self.children.shadow = Moveable"), "unused shadow still allocated");
        require(cards.contains("G.shared_shadow:draw_shader"), "visible card shadows removed");
        String text = read(archive, "engine/text.lua");
        require(text.contains("self:lite_glyph(old_letter, c)"), "glyph reuse missing");
        require(text.contains("DynaText.lite_release_letters(old_letters, current_letter)"),
            "unused glyph cleanup missing");
    }

    private static String read(ZipFile archive, String name) throws Exception {
        ZipEntry entry = archive.getEntry(name);
        require(entry != null, name + " missing");
        return new String(archive.getInputStream(entry).readAllBytes(), StandardCharsets.UTF_8);
    }

    private static void require(boolean condition, String message) {
        if (!condition) {
            throw new IllegalStateException(message);
        }
    }
}
