# Cathode Rays
Website and its custom static website generator built with Lua.

## Usage

`lua cathoderays.lua [command] [--flags]`

**Commands:**
- *build* - builds the full website structure.
  - `--debug` prints extra information on the terminal.
- *serve* - calls `penguin` web server pointing to the `/build` dir.
- *clean* - cleans the build folder.
- TBD *vacuum* - runs the sh from `/vacuum` to ingest the data.
- TBD *release* - uploads the built website to cloudflare pages.

----------

### Dependencies
- **Lua** - we need lua to run lua code. https://www.lua.org
- **etlua** - inline lua code in HTML templates or other files. https://github.com/leafo/etlua
- **discount** - convert Markdown to HTML. https://asbradbury.org/projects/lua-discount
- **luafilesystem** - easier to browse the file system. https://github.com/lunarmodules/luafilesystem
- **lyaml** - to parse YAML frontmatter in pages. https://github.com/gvvaughan/lyaml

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
