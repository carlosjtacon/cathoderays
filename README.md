# Cathode Rays
Website built with Lua.

## Usage

`lua cathoderays.lua [build|ingest|serve|release]`

**Arguments:**
- *build* - builds the full website (!add a way to limit the built to specific files in the future)
- *ingest* - runs the sh from `/vacuum` to ingest the data
- *serve* - calls `penguin` web server pointing to the `/build` dir.
- *clean* - cleanup the build folder.
- *release* - uploads the built website to cloudflare pages

----------

### Dependencies
- **Lua** - we need lua to run lua code. https://www.lua.org
- **etlua** - inline lua code in HTML templates or other files. https://github.com/leafo/etlua
- **discount** - convert Markdown to HTML. https://asbradbury.org/projects/lua-discount
- **luafilesystem** - easier to browse the file system. https://github.com/lunarmodules/luafilesystem
- **lyaml** - to parse front matter in pages. https://github.com/gvvaughan/lyaml

```
brew install lua
brew install luarocks

luarocks install etlua
luarocks install lua-discount
luarocks install luafilesystem
luarocks install lyaml
```

- **Penguin** - a web server to preview the website and changes, needs rust and cargo. https://github.com/LukasKalbertodt/penguin


```
cargo install penguin-app
```
