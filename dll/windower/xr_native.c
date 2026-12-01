/* xirange for Windower 4: a small Lua C module, for what Windower's Lua (plain Lua 5.1: no LuaJIT, no ffi) cannot do
 * itself. Ashita's xirange does the same through ffi (addon/xirange/xr_share.lua, xr_xihdui_ffi.lua).
 *   share_write(index, dist, argb, text, flags)   the shared block Local\xirange_<pid> (TECHNICAL.md, "The shared
 *                                                 block"), made on first use: this frame's target. true if written
 *   share_close()                                 the block left with no target, then let go
 *   modules()                                     the game's loaded modules: { { name = ..., h = <light userdata> } },
 *                                                 nil if Windows says no
 *   count()                                       how many modules are loaded, nil if Windows says no
 *   proc(h, name)                                 a module's export (light userdata), nil if it has none
 *   call(p, name)                                 that export (name: its name) called with nothing (xihdui's
 *                                                 xh_targetrow, xh_distance_on): its result as a number, nil if
 *                                                 its module is no longer loaded
 * Windower's addons load native code with package.loadlib; this calls Lua through Windower's LuaCore.dll (an import
 * library made from luacore.def at build time; nothing of Windower's is in the repository). Built by build.sh into
 * xirange-<version>-windower.dll: a new name each version, as Windower keeps a loaded DLL until the game closes. */
#include <windows.h>
#include <psapi.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stddef.h>

/* --- the Lua 5.1 API this uses (lua.h and lauxlib.h's declarations, as LuaCore.dll exports them) */
typedef struct lua_State lua_State;
typedef double lua_Number;
typedef int (*lua_CFunction)(lua_State *L);
typedef struct { const char *name; lua_CFunction func; } luaL_Reg;
extern lua_Number lua_tonumber(lua_State *L, int idx);
extern const char *lua_tolstring(lua_State *L, int idx, size_t *len);
extern void *lua_touserdata(lua_State *L, int idx);
extern void lua_pushnumber(lua_State *L, lua_Number n);
extern void lua_pushstring(lua_State *L, const char *s);
extern void lua_pushnil(lua_State *L);
extern void lua_pushboolean(lua_State *L, int b);
extern void lua_pushlightuserdata(lua_State *L, void *p);
extern void lua_createtable(lua_State *L, int narr, int nrec);
extern void lua_setfield(lua_State *L, int idx, const char *k);
extern void lua_rawseti(lua_State *L, int idx, int n);
extern void luaL_register(lua_State *L, const char *libname, const luaL_Reg *l);
extern const char *luaL_checklstring(lua_State *L, int narg, size_t *l);

/* --- the shared block: the layout xr_share.lua declares (100 bytes, little-endian, no padding) */
typedef struct {
    uint32_t magic, version;
    volatile uint32_t seq;
    uint32_t frame;
    uint32_t t_index; float t_dist; uint32_t t_argb; char t_text[24];
    uint8_t reserved[40];
    uint32_t flags;
    uint32_t size;
} block_t;
_Static_assert(sizeof(block_t) == 100, "the shared block is 100 bytes");

static HANDLE map;
static block_t *blk;
static int refused;

static block_t *block(void) {
    if (blk || refused) return blk;
    char name[48];
    snprintf(name, sizeof name, "Local\\xirange_%lu", GetCurrentProcessId());
    map = CreateFileMappingA(INVALID_HANDLE_VALUE, NULL, PAGE_READWRITE, 0, 4096, name);
    if (!map) { refused = 1; return NULL; }
    blk = MapViewOfFile(map, FILE_MAP_WRITE | FILE_MAP_READ, 0, 0, 4096);
    if (!blk) { CloseHandle(map); map = NULL; refused = 1; return NULL; }
    blk->magic = 0x474E5258; blk->version = 1; blk->size = sizeof(block_t);
    if (blk->seq % 2 == 1) blk->seq++;            /* (a write cut short before a reload: even again, or never read) */
    memset(blk->reserved, 0, sizeof blk->reserved);
    return blk;
}

static void write_block(block_t *b, uint32_t index, float dist, uint32_t argb, const char *text, uint32_t flags) {
    b->seq++; MemoryBarrier();                    /* (odd: being written) */
    b->frame++;
    b->t_index = index; b->t_dist = dist; b->t_argb = argb;
    memset(b->t_text, 0, sizeof b->t_text);
    if (text) strncpy(b->t_text, text, sizeof b->t_text - 1);
    b->flags = flags;
    MemoryBarrier(); b->seq++;                    /* (even: whole) */
}

static uint32_t u32(lua_State *L, int i) { return (uint32_t)(int64_t)lua_tonumber(L, i); }

static int share_write(lua_State *L) {
    block_t *b = block();
    if (b) write_block(b, u32(L, 1), (float)lua_tonumber(L, 2), u32(L, 3), lua_tolstring(L, 4, NULL), u32(L, 5));
    lua_pushboolean(L, b != NULL);
    return 1;
}

static int share_close(lua_State *L) {
    (void)L;
    if (blk) {
        write_block(blk, 0, 0, 0, "", 0);
        UnmapViewOfFile(blk); CloseHandle(map);
    }
    blk = NULL; map = NULL;
    return 0;
}

static HMODULE mods[1024];
static int enum_modules(void) {
    DWORD need = 0;
    if (!EnumProcessModules(GetCurrentProcess(), mods, sizeof mods, &need)) return -1;
    DWORD n = need / sizeof(HMODULE);
    return (int)(n > 1024 ? 1024 : n);
}

static int count(lua_State *L) {
    int n = enum_modules();
    if (n < 0) lua_pushnil(L); else lua_pushnumber(L, n);
    return 1;
}

static int modules(lua_State *L) {
    int n = enum_modules();
    if (n < 0) { lua_pushnil(L); return 1; }
    lua_createtable(L, n, 0);
    int k = 0;
    char name[MAX_PATH];
    for (int i = 0; i < n; i++) {
        DWORD len = GetModuleBaseNameA(GetCurrentProcess(), mods[i], name, sizeof name);
        if (len == 0) continue;                   /* (a name that cannot be read: left out) */
        name[len < sizeof name ? len : sizeof name - 1] = 0;
        lua_createtable(L, 0, 2);
        lua_pushstring(L, name); lua_setfield(L, -2, "name");
        lua_pushlightuserdata(L, mods[i]); lua_setfield(L, -2, "h");
        lua_rawseti(L, -2, ++k);
    }
    return 1;
}

static int proc(lua_State *L) {
    HMODULE h = lua_touserdata(L, 1);
    const char *name = luaL_checklstring(L, 2, NULL);
    FARPROC p = h ? GetProcAddress(h, name) : NULL;
    if (p) lua_pushlightuserdata(L, (void *)p); else lua_pushnil(L);
    return 1;
}

/* The export's module is held for the call, and only while it is still the module that gives that export: xirange
 * takes no lasting reference on xihdui's DLL, and an xihdui that never installed (no HD files yet) never pins it, so
 * unloading or reloading xihdui can free it under a kept address. A call there would crash the game, past any pcall.
 * Gone (or another module mapped there now): nil, and xirange looks for xihdui again. Held across the call, as
 * Windower's addons run their Lua off the game's thread. */
static int call(lua_State *L) {
    unsigned (*f)(void) = (unsigned (*)(void))lua_touserdata(L, 1);
    const char *name = lua_tolstring(L, 2, NULL);
    HMODULE m = NULL;
    if (!f || !name || !GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCSTR)f, &m) || !m) {
        lua_pushnil(L); return 1;
    }
    if (GetProcAddress(m, name) != (FARPROC)f) { FreeLibrary(m); lua_pushnil(L); return 1; }
    uint32_t r = f();
    FreeLibrary(m);
    lua_pushnumber(L, (lua_Number)r);             /* (unsigned: xh_targetrow's "never drawn" is ~0u, not -1) */
    return 1;
}

__declspec(dllexport) int luaopen_xirange(lua_State *L) {
    static const luaL_Reg f[] = { { "share_write", share_write }, { "share_close", share_close }, { "modules", modules },
                                  { "count", count }, { "proc", proc }, { "call", call }, { NULL, NULL } };
    luaL_register(L, "xirange_native", f);
    return 1;
}
