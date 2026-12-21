#!/usr/bin/env python3
"""Generate a ready-to-open PocketShelf.xcodeproj without requiring XcodeGen."""

from __future__ import annotations

import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "PocketShelf.xcodeproj"


def uid(name: str) -> str:
    digest = hashlib.sha1(name.encode("utf-8")).hexdigest().upper()
    return digest[:24]


APP_SOURCES = [
    "App/PocketShelfApp.swift",
    "App/AppModel.swift",
    "Models/ShelfItem.swift",
    "Models/SampleShelf.swift",
    "Models/ShelfStore.swift",
    "Bridge/HandoffRouter.swift",
    "Bridge/BridgePayload.swift",
    "Bridge/BridgeDispatcher.swift",
    "Bridge/BridgeLogEntry.swift",
    "Bridge/MCPToolCatalog.swift",
    "Bridge/LocalWebServer.swift",
    "Bridge/AIConnectWebView.swift",
    "Bridge/ScriptMessageBridge.swift",
    "Views/RootTabView.swift",
    "Views/ShelfListView.swift",
    "Views/ItemDetailView.swift",
    "Views/AddItemView.swift",
    "Views/AIConnectView.swift",
    "Views/BridgeLogView.swift",
]

TEST_SOURCES = [
    "Tests/PocketShelfCoreTests/HandoffRouterTests.swift",
    "Tests/PocketShelfCoreTests/BridgeDispatcherTests.swift",
    "Tests/PocketShelfCoreTests/ShelfStoreTests.swift",
    "Models/ShelfItem.swift",
    "Models/SampleShelf.swift",
    "Models/ShelfStore.swift",
    "Bridge/HandoffRouter.swift",
    "Bridge/BridgePayload.swift",
    "Bridge/BridgeDispatcher.swift",
    "Bridge/BridgeLogEntry.swift",
    "Bridge/MCPToolCatalog.swift",
]


def file_ref(path: str, last_known: str) -> str:
    return (
        f"\t\t{uid('ref:' + path)} /* {Path(path).name} */ = "
        f"{{isa = PBXFileReference; lastKnownFileType = {last_known}; path = {path}; sourceTree = SOURCE_ROOT; }};"
    )


def build_file(path: str, target: str) -> str:
    return (
        f"\t\t{uid('build:' + target + ':' + path)} /* {Path(path).name} in Sources */ = "
        f"{{isa = PBXBuildFile; fileRef = {uid('ref:' + path)} /* {Path(path).name} */; }};"
    )


def main() -> None:
    PROJECT.mkdir(parents=True, exist_ok=True)
    (PROJECT / "project.xcworkspace").mkdir(exist_ok=True)
    (PROJECT / "xcshareddata" / "xcschemes").mkdir(parents=True, exist_ok=True)

    objects: list[str] = []

    all_swift = sorted(set(APP_SOURCES + TEST_SOURCES))
    for path in all_swift:
        objects.append(file_ref(path, "sourcecode.swift"))

    objects.append(
        f"\t\t{uid('ref:Web')} /* Web */ = {{isa = PBXFileReference; lastKnownFileType = folder; path = Web; sourceTree = SOURCE_ROOT; }};"
    )
    objects.append(
        f"\t\t{uid('ref:assets')} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = PocketShelf/Assets.xcassets; sourceTree = SOURCE_ROOT; }};"
    )
    objects.append(
        f"\t\t{uid('ref:plist')} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = PocketShelf/Info.plist; sourceTree = SOURCE_ROOT; }};"
    )
    objects.append(
        f"\t\t{uid('ref:app')} /* PocketShelf.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = PocketShelf.app; sourceTree = BUILT_PRODUCTS_DIR; }};"
    )
    objects.append(
        f"\t\t{uid('ref:tests')} /* PocketShelfTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = PocketShelfTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};"
    )

    for path in APP_SOURCES:
        objects.append(build_file(path, "app"))
    for path in TEST_SOURCES:
        objects.append(build_file(path, "tests"))
    objects.append(
        f"\t\t{uid('build:app:Web')} /* Web in Resources */ = {{isa = PBXBuildFile; fileRef = {uid('ref:Web')} /* Web */; }};"
    )
    objects.append(
        f"\t\t{uid('build:app:assets')} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {uid('ref:assets')} /* Assets.xcassets */; }};"
    )

    def group(name: str, children: list[str], path: str | None = None) -> str:
        kids = "\n".join(f"\t\t\t\t{child}," for child in children)
        path_line = f"\n\t\t\tpath = {path};" if path else ""
        return (
            f"\t\t{uid('group:' + name)} /* {name} */ = {{\n"
            f"\t\t\tisa = PBXGroup;\n"
            f"\t\t\tchildren = (\n{kids}\n\t\t\t);{path_line}\n"
            f"\t\t\tname = {name};\n"
            f"\t\t\tsourceTree = \"<group>\";\n"
            f"\t\t}};"
        )

    objects.append(
        group(
            "App",
            [f"{uid('ref:' + p)} /* {Path(p).name} */" for p in APP_SOURCES if p.startswith("App/")],
        )
    )
    objects.append(
        group(
            "Models",
            [f"{uid('ref:' + p)} /* {Path(p).name} */" for p in APP_SOURCES if p.startswith("Models/")],
        )
    )
    objects.append(
        group(
            "Bridge",
            [f"{uid('ref:' + p)} /* {Path(p).name} */" for p in APP_SOURCES if p.startswith("Bridge/")],
        )
    )
    objects.append(
        group(
            "Views",
            [f"{uid('ref:' + p)} /* {Path(p).name} */" for p in APP_SOURCES if p.startswith("Views/")],
        )
    )
    objects.append(
        group(
            "Tests",
            [f"{uid('ref:' + p)} /* {Path(p).name} */" for p in TEST_SOURCES if p.startswith("Tests/")],
        )
    )
    objects.append(
        group(
            "PocketShelfResources",
            [
                f"{uid('ref:Web')} /* Web */",
                f"{uid('ref:assets')} /* Assets.xcassets */",
                f"{uid('ref:plist')} /* Info.plist */",
            ],
        )
    )
    objects.append(
        group(
            "Products",
            [
                f"{uid('ref:app')} /* PocketShelf.app */",
                f"{uid('ref:tests')} /* PocketShelfTests.xctest */",
            ],
        )
    )
    objects.append(
        f"\t\t{uid('group:root')} = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{uid('group:App')} /* App */,\n"
        f"\t\t\t\t{uid('group:Models')} /* Models */,\n"
        f"\t\t\t\t{uid('group:Bridge')} /* Bridge */,\n"
        f"\t\t\t\t{uid('group:Views')} /* Views */,\n"
        f"\t\t\t\t{uid('group:Tests')} /* Tests */,\n"
        f"\t\t\t\t{uid('group:PocketShelfResources')} /* PocketShelfResources */,\n"
        f"\t\t\t\t{uid('group:Products')} /* Products */,\n"
        f"\t\t\t);\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )

    app_sources = ",\n".join(
        f"\t\t\t\t{uid('build:app:' + p)} /* {Path(p).name} in Sources */" for p in APP_SOURCES
    )
    test_sources = ",\n".join(
        f"\t\t\t\t{uid('build:tests:' + p)} /* {Path(p).name} in Sources */" for p in TEST_SOURCES
    )
    objects.append(
        f"\t\t{uid('phase:app:sources')} /* Sources */ = {{\n"
        f"\t\t\tisa = PBXSourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n{app_sources},\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:tests:sources')} /* Sources */ = {{\n"
        f"\t\t\tisa = PBXSourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n{test_sources},\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:app:frameworks')} /* Frameworks */ = {{\n"
        f"\t\t\tisa = PBXFrameworksBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:tests:frameworks')} /* Frameworks */ = {{\n"
        f"\t\t\tisa = PBXFrameworksBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:app:resources')} /* Resources */ = {{\n"
        f"\t\t\tisa = PBXResourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n"
        f"\t\t\t\t{uid('build:app:assets')} /* Assets.xcassets in Resources */,\n"
        f"\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:app:copyweb')} /* Copy Web assets */ = {{\n"
        f"\t\t\tisa = PBXShellScriptBuildPhase;\n"
        f"\t\t\talwaysOutOfDate = 1;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n\t\t\t);\n"
        f"\t\t\tinputPaths = (\n\t\t\t);\n"
        f"\t\t\tname = \"Copy Web assets\";\n"
        f"\t\t\toutputPaths = (\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t\tshellPath = /bin/sh;\n"
        f"\t\t\tshellScript = \"sh \\\"${{SRCROOT}}/scripts/copy_web_resources.sh\\\"\\n\";\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('phase:tests:resources')} /* Resources */ = {{\n"
        f"\t\t\tisa = PBXResourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )

    objects.append(
        f"\t\t{uid('target:app')} /* PocketShelf */ = {{\n"
        f"\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {uid('cfglist:app')} /* Build configuration list for PBXNativeTarget \"PocketShelf\" */;\n"
        f"\t\t\tbuildPhases = (\n"
        f"\t\t\t\t{uid('phase:app:sources')} /* Sources */,\n"
        f"\t\t\t\t{uid('phase:app:frameworks')} /* Frameworks */,\n"
        f"\t\t\t\t{uid('phase:app:resources')} /* Resources */,\n"
        f"\t\t\t\t{uid('phase:app:copyweb')} /* Copy Web assets */,\n"
        f"\t\t\t);\n"
        f"\t\t\tbuildRules = (\n\t\t\t);\n"
        f"\t\t\tdependencies = (\n\t\t\t);\n"
        f"\t\t\tname = PocketShelf;\n"
        f"\t\t\tproductName = PocketShelf;\n"
        f"\t\t\tproductReference = {uid('ref:app')} /* PocketShelf.app */;\n"
        f"\t\t\tproductType = \"com.apple.product-type.application\";\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('target:tests')} /* PocketShelfTests */ = {{\n"
        f"\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {uid('cfglist:tests')} /* Build configuration list for PBXNativeTarget \"PocketShelfTests\" */;\n"
        f"\t\t\tbuildPhases = (\n"
        f"\t\t\t\t{uid('phase:tests:sources')} /* Sources */,\n"
        f"\t\t\t\t{uid('phase:tests:frameworks')} /* Frameworks */,\n"
        f"\t\t\t\t{uid('phase:tests:resources')} /* Resources */,\n"
        f"\t\t\t);\n"
        f"\t\t\tbuildRules = (\n\t\t\t);\n"
        f"\t\t\tdependencies = (\n\t\t\t);\n"
        f"\t\t\tname = PocketShelfTests;\n"
        f"\t\t\tproductName = PocketShelfTests;\n"
        f"\t\t\tproductReference = {uid('ref:tests')} /* PocketShelfTests.xctest */;\n"
        f"\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";\n"
        f"\t\t}};"
    )

    common = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				GCC_NO_COMMON_BLOCKS = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				SDKROOT = iphoneos;
				SWIFT_STRICT_CONCURRENCY = complete;
				SWIFT_VERSION = 6.0;
"""
    objects.append(
        f"\t\t{uid('cfg:project:debug')} /* Debug */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{common}"
        f"\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n"
        f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Debug;\n"
        f"\t\t}};"
    )
    objects.append(
        f"\t\t{uid('cfg:project:release')} /* Release */ = {{\n"
        f"\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{{common}"
        f"\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n"
        f"\t\t\t}};\n"
        f"\t\t\tname = Release;\n"
        f"\t\t}};"
    )

    app_settings = """
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_STYLE = Automatic;
				ENABLE_USER_SCRIPT_SANDBOXING = NO;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = PocketShelf/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = \"$(inherited) @executable_path/Frameworks\";
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = dev.pocketshelf.PocketShelf;
				PRODUCT_NAME = \"$(TARGET_NAME)\";
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""
    test_settings = """
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = YES;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = dev.pocketshelf.PocketShelfTests;
				PRODUCT_NAME = \"$(TARGET_NAME)\";
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""
    for kind, settings in (("app", app_settings), ("tests", test_settings)):
        for config in ("debug", "release"):
            objects.append(
                f"\t\t{uid(f'cfg:{kind}:{config}')} /* {config.title()} */ = {{\n"
                f"\t\t\tisa = XCBuildConfiguration;\n"
                f"\t\t\tbuildSettings = {{{settings}\t\t\t}};\n"
                f"\t\t\tname = {config.title()};\n"
                f"\t\t}};"
            )

    objects.append(
        f"\t\t{uid('cfglist:project')} /* Build configuration list for PBXProject \"PocketShelf\" */ = {{\n"
        f"\t\t\tisa = XCConfigurationList;\n"
        f"\t\t\tbuildConfigurations = (\n"
        f"\t\t\t\t{uid('cfg:project:debug')} /* Debug */,\n"
        f"\t\t\t\t{uid('cfg:project:release')} /* Release */,\n"
        f"\t\t\t);\n"
        f"\t\t\tdefaultConfigurationIsVisible = 0;\n"
        f"\t\t\tdefaultConfigurationName = Release;\n"
        f"\t\t}};"
    )
    for kind, title in (("app", "PocketShelf"), ("tests", "PocketShelfTests")):
        objects.append(
            f"\t\t{uid('cfglist:' + kind)} /* Build configuration list for PBXNativeTarget \"{title}\" */ = {{\n"
            f"\t\t\tisa = XCConfigurationList;\n"
            f"\t\t\tbuildConfigurations = (\n"
            f"\t\t\t\t{uid(f'cfg:{kind}:debug')} /* Debug */,\n"
            f"\t\t\t\t{uid(f'cfg:{kind}:release')} /* Release */,\n"
            f"\t\t\t);\n"
            f"\t\t\tdefaultConfigurationIsVisible = 0;\n"
            f"\t\t\tdefaultConfigurationName = Release;\n"
            f"\t\t}};"
        )

    objects.append(
        f"\t\t{uid('project')} /* Project object */ = {{\n"
        f"\t\t\tisa = PBXProject;\n"
        f"\t\t\tattributes = {{\n"
        f"\t\t\t\tBuildIndependentTargetsInParallel = 1;\n"
        f"\t\t\t\tLastSwiftUpdateCheck = 1600;\n"
        f"\t\t\t\tLastUpgradeCheck = 1600;\n"
        f"\t\t\t}};\n"
        f"\t\t\tbuildConfigurationList = {uid('cfglist:project')} /* Build configuration list for PBXProject \"PocketShelf\" */;\n"
        f"\t\t\tcompatibilityVersion = \"Xcode 14.0\";\n"
        f"\t\t\tdevelopmentRegion = en;\n"
        f"\t\t\thasScannedForEncodings = 0;\n"
        f"\t\t\tknownRegions = (\n\t\t\t\ten,\n\t\t\t\tBase,\n\t\t\t);\n"
        f"\t\t\tmainGroup = {uid('group:root')};\n"
        f"\t\t\tproductRefGroup = {uid('group:Products')} /* Products */;\n"
        f"\t\t\tprojectDirPath = \"\";\n"
        f"\t\t\tprojectRoot = \"\";\n"
        f"\t\t\ttargets = (\n"
        f"\t\t\t\t{uid('target:app')} /* PocketShelf */,\n"
        f"\t\t\t\t{uid('target:tests')} /* PocketShelfTests */,\n"
        f"\t\t\t);\n"
        f"\t\t}};"
    )

    pbx = (
        "// !$*UTF8*$!\n"
        "{\n"
        "\tarchiveVersion = 1;\n"
        "\tclasses = {\n"
        "\t};\n"
        "\tobjectVersion = 56;\n"
        "\tobjects = {\n"
        + "\n".join(objects)
        + "\n\t};\n"
        f"\trootObject = {uid('project')} /* Project object */;\n"
        "}\n"
    )
    (PROJECT / "project.pbxproj").write_text(pbx)

    (PROJECT / "project.xcworkspace" / "contents.xcworkspacedata").write_text(
        """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
"""
    )

    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{uid('target:app')}"
               BuildableName = "PocketShelf.app"
               BlueprintName = "PocketShelf"
               ReferencedContainer = "container:PocketShelf.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES"
      shouldAutocreateTestPlan = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{uid('target:tests')}"
               BuildableName = "PocketShelfTests.xctest"
               BlueprintName = "PocketShelfTests"
               ReferencedContainer = "container:PocketShelf.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{uid('target:app')}"
            BuildableName = "PocketShelf.app"
            BlueprintName = "PocketShelf"
            ReferencedContainer = "container:PocketShelf.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{uid('target:app')}"
            BuildableName = "PocketShelf.app"
            BlueprintName = "PocketShelf"
            ReferencedContainer = "container:PocketShelf.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (PROJECT / "xcshareddata" / "xcschemes" / "PocketShelf.xcscheme").write_text(scheme)
    print(f"Wrote {PROJECT}")


if __name__ == "__main__":
    main()
