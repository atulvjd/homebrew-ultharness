class Ultharness < Formula
  desc "Local desktop workspace for coding agents and recurring operations"
  homepage "https://github.com/atulvjd/ultharness"
  url "https://github.com/atulvjd/ultharness/archive/7fce2891be1ccc9621a2561c1678a04ed0bffb75.tar.gz"
  version "0.15.0"
  sha256 "82b48661ca4a1ebd1fc45a4eff0c828eddb7646dce610374786bba1b563a0c48"

  depends_on macos: :sonoma
  depends_on "node"

  def install
    app = buildpath/"Ultharness.app"
    contents = app/"Contents"
    resources = contents/"Resources"
    (contents/"MacOS").mkpath
    (resources/"app").mkpath
    (resources/"app").install Dir["*.mjs"], "package.json", "README.md", "public"
    (resources/"app/desktop").install "desktop/server-entry.mjs"
    (resources/"app/scripts").install "scripts/openclaw-mcp.mjs", "scripts/aim.mjs"

    # The desktop launcher expects runtime/node, npm and npx. Use the declared
    # Homebrew dependency at its stable opt path, including its shared libraries.
    # Scripts keep external symlinks out of the signed application bundle.
    runtime = resources/"runtime"
    runtime.mkpath
    %w[node npm npx].each do |command|
      argument = if command == "node"
        ""
      else
        command_path = formula_opt_bin("node")/command
        "\"#{command_path}\" "
      end
      (runtime/command).write <<~SH
        #!/bin/bash
        exec "#{formula_opt_bin("node")}/node" #{argument}"$@"
      SH
      (runtime/command).chmod 0755
    end

    (contents/"Info.plist").write <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0"><dict>
      <key>CFBundleName</key><string>Ultharness</string>
      <key>CFBundleDisplayName</key><string>Ultharness</string>
      <key>CFBundleIdentifier</key><string>local.ultharness.desktop</string>
      <key>CFBundleExecutable</key><string>Ultharness</string>
      <key>CFBundlePackageType</key><string>APPL</string>
      <key>CFBundleShortVersionString</key><string>#{version}</string>
      <key>CFBundleVersion</key><string>#{version}</string>
      <key>CFBundleIconFile</key><string>Ultharness.icns</string>
      <key>LSMinimumSystemVersion</key><string>14.0</string>
      <key>NSHighResolutionCapable</key><true/>
      <key>NSPrincipalClass</key><string>NSApplication</string>
      <key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
      <key>NSHumanReadableCopyright</key><string>Ultharness</string>
      </dict></plist>
    XML
    (contents/"PkgInfo").write "APPL????"
    cache = buildpath/".module-cache"
    cache.mkpath
    arch = Hardware::CPU.arm? ? "arm64" : "x86_64"
    system "/usr/bin/xcrun", "swiftc", "-parse-as-library", "-swift-version", "5", "-O",
           "-target", "#{arch}-apple-macosx14.0", "-module-cache-path", cache,
           "-framework", "AppKit", "-framework", "WebKit", "desktop/Ultharness.swift",
           "-o", contents/"MacOS/Ultharness"
    system "/usr/bin/xcrun", "swift", "-module-cache-path", cache,
           "desktop/make-icon.swift", buildpath/"Ultharness.iconset"
    # Wrap the upstream PNGs in ICNS without iconutil's graphics-service dependency.
    icon_types = {
      "icp4" => "icon_16x16.png",
      "icp5" => "icon_32x32.png",
      "icp6" => "icon_32x32@2x.png",
      "ic07" => "icon_128x128.png",
      "ic08" => "icon_256x256.png",
      "ic09" => "icon_512x512.png",
      "ic10" => "icon_512x512@2x.png",
    }
    chunks = +"".b
    icon_types.each do |type, filename|
      data = (buildpath/"Ultharness.iconset"/filename).binread
      chunks << type << [data.bytesize + 8].pack("N") << data
    end
    (resources/"Ultharness.icns").binwrite("icns" + [chunks.bytesize + 8].pack("N") + chunks)
    system "/usr/bin/codesign", "--force", "--sign", "-", app
    system "/usr/bin/codesign", "--verify", "--deep", "--strict", app
    prefix.install app
    bin.mkpath
    (bin/"ultharness").write <<~SH
      #!/bin/bash
      exec /usr/bin/open "#{opt_prefix}/Ultharness.app" --args "$@"
    SH
    (bin/"ultharness").chmod 0755
  end

  def caveats
    <<~EOS
      Launch with: ultharness
      Reveal the app: open -R "#{opt_prefix}/Ultharness.app"

      The native window is compiled locally and ad hoc signed.
      Node.js, npm and npx are provided by Homebrew's node dependency.
      Keep the app in Homebrew; copying it to another Mac is not supported.
      Personal settings and workspaces remain in:
        ~/Library/Application Support/Ultharness
      Project access and optional feature permissions still require approval.
      Agent CLIs, provider accounts and API credentials are configured separately.
      Quit other Ultharness copies before starting this one.
    EOS
  end

  test do
    app = prefix/"Ultharness.app"
    resources = app/"Contents/Resources"
    assert_equal version.to_s, shell_output(
      "/usr/bin/plutil -extract CFBundleShortVersionString raw '#{app}/Contents/Info.plist'",
    ).strip
    assert_predicate app/"Contents/MacOS/Ultharness", :executable?
    assert_predicate bin/"ultharness", :executable?
    assert_path_exists resources/"Ultharness.icns"
    assert_match "#{opt_prefix}/Ultharness.app", (bin/"ultharness").read
    system "/usr/bin/codesign", "--verify", "--deep", "--strict", app
    system "/bin/bash", "-n", bin/"ultharness"
    %w[node npm npx].each do |command|
      assert_predicate resources/"runtime"/command, :executable?
    end
    node = resources/"runtime/node"
    assert_match(/^v\d+\./, shell_output("#{node} --version"))
    assert_match(/^\d+\./, shell_output("#{resources}/runtime/npm --version"))

    # Exercise the installed engine and frontend with isolated temporary data.
    (testpath/"smoke.mjs").write <<~JS
      import assert from 'node:assert/strict';
      import { once } from 'node:events';
      import { createApp } from '#{resources}/app/server.mjs';
      const app = createApp({ dataDir: process.argv[2], root: process.argv[3] });
      try {
        app.server.listen(0, '127.0.0.1');
        await once(app.server, 'listening');
        const base = `http://127.0.0.1:${app.server.address().port}`;
        const response = await fetch(base + '/api/state');
        assert.equal(response.status, 200);
        assert.equal((await response.json()).projects[0].path, process.argv[3]);
        const page = await fetch(base);
        assert.equal(page.status, 200);
        assert.match(await page.text(), /Ultharness/i);
        console.log('engine-ready');
      } finally {
        await app.close();
      }
    JS
    (testpath/"project").mkpath
    assert_match "engine-ready", shell_output(
      "#{node} #{testpath}/smoke.mjs #{testpath}/data #{testpath}/project",
    )
    assert_path_exists testpath/"data/workspace.sqlite"
    refute_path_exists resources/"app/.env"
    refute_path_exists resources/"app/.ultharness"
  end
end
