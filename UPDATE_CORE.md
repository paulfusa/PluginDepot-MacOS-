# Updating Rust Core

## Rebuilding the Rust Core

If you make changes to the Rust code base:

```bash
cd "/Users/USERNAME/Documents/VS Code Local/plugindepot-core"
cargo build --release
cp target/release/libplugindepot_core.a "../xCode Local/PluginDepot/PluginDepot/RustCore/"
```

Then rebuild in Xcode (⇧⌘K to clean, then ⌘B to build).

s