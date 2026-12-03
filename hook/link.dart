import 'package:code_assets/code_assets.dart';
import 'package:fast_xlsx/src/hook/native_symbols.dart';
import 'package:fast_xlsx/src/hook/record_use_mapping.g.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await link(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final assets = input.assets.code.toList();
    if (assets.isEmpty) return;
    final symbols = nativeSymbolsToKeep(input.recordedUses);
    if (symbols != null && symbols.isEmpty) return;

    final asset = assets.single;
    if (asset.linkMode is DynamicLoadingBundled) {
      // Dynamic-only releases cannot be relinked, but can still be omitted
      // entirely when the application doesn't use any native entry point.
      output.assets.code.add(asset);
      return;
    }

    final os = input.config.code.targetOS;
    final libraries = switch (os) {
      OS.macOS => ['iconv'],
      OS.linux => ['gcc_s', 'util', 'rt', 'pthread', 'm', 'dl'],
      // The Rust archive alone does not select the MSVC runtime when linking
      // a DLL. Include its startup code, exception handling and C functions.
      OS.windows => [
        'msvcrt',
        'vcruntime',
        'ucrt',
        'kernel32',
        'ntdll',
        'userenv',
        'ws2_32',
        'dbghelp',
      ],
      _ => throw UnsupportedError('Unsupported target: $os'),
    };
    await CLinker.library(
      name: 'fast_xlsx_native',
      assetName: bindingsAssetName,
      sources: [asset.file!.toFilePath()],
      libraries: libraries,
      linkModePreference: LinkModePreference.dynamic,
      // In modes without recorded uses preserve every public FFI entry point.
      // An explicit list also exports these symbols on Windows.
      linkerOptions: LinkerOptions.treeshake(
        symbolsToKeep: symbols ?? recordUseMapping.values.toSet(),
      ),
    ).run(input: input, output: output);
  });
}
