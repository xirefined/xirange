--[[
* xirange - the distances shared with other addons: a block of named shared memory, Local\xirange_<pid>, written each
* frame. xihdui draws your target's distance in the game's Target window from it; ximap asks it for the distance to
* the entity it tracks (it writes the index, xirange answers). Its layout is in TECHNICAL.md ("The shared block"):
* fields only added at the end (size grows, version stays); a field moved or removed bumps VERSION.
--]]

local ffi = require 'ffi';

ffi.cdef[[
    typedef struct {
        uint32_t magic, version;
        volatile uint32_t seq;
        uint32_t frame;
        uint32_t t_index; float t_dist; uint32_t t_argb; char t_text[24];
        volatile uint32_t track_req;
        uint32_t track_index; float track_dist; uint32_t track_argb; char track_text[24];
        uint32_t flags;
        uint32_t size;
    } xirange_block_t;
    void * __stdcall CreateFileMappingA(void *file, void *attrs, unsigned long protect, unsigned long size_hi, unsigned long size_lo, const char *name);
    void * __stdcall MapViewOfFile(void *mapping, unsigned long access, unsigned long off_hi, unsigned long off_lo, size_t bytes);
    int __stdcall UnmapViewOfFile(const void *view);
    int __stdcall CloseHandle(void *handle);
    unsigned long __stdcall GetCurrentProcessId(void);
]]

local share = { MAGIC = 0x474E5258, VERSION = 1, SIZE = 100 };   -- (SIZE: the bytes laid out, this field's end)
local map, view, blk = nil, nil, nil;   -- (the mapping, its view as Windows gave it, the block there)

-- the block, made (or opened, if it is still there from before a reload) on first use; nil if Windows says no
local function block()
    if (blk ~= nil or map == false) then return blk; end
    local name = ('Local\\xirange_%d'):format(ffi.C.GetCurrentProcessId());
    local h = ffi.C.CreateFileMappingA(ffi.cast('void*', -1), nil, 0x04, 0, 4096, name);   -- (the page file; read/write)
    if (h == nil) then map = false; return nil; end
    local v = ffi.C.MapViewOfFile(h, 0x0002 + 0x0004, 0, 0, 4096);                       -- (FILE_MAP_WRITE | READ)
    if (v == nil) then ffi.C.CloseHandle(h); map = false; return nil; end
    map, view, blk = h, v, ffi.cast('xirange_block_t*', v);
    blk.magic, blk.version, blk.size = share.MAGIC, share.VERSION, share.SIZE;
    -- (odd: a write cut short before a reload, the block kept by its readers; even again, or they never read it)
    if (blk.seq % 2 == 1) then blk.seq = blk.seq + 1; end
    return blk;
end

local function put(dst, s) ffi.copy(dst, s:sub(1, 23)); end   -- (ffi.copy of a string adds its NUL)

-- what ximap wants measured (an entity index), 0 for nothing
function share.track_request()
    local b = block();
    return b ~= nil and tonumber(b.track_req) or 0;
end

--[[ This frame's numbers: t (the target: index, dist, argb, text) and k (the tracked one: the same, or nil), flags. --]]
function share.write(t, k, flags)
    local b = block();
    if (b == nil) then return false; end
    b.seq = b.seq + 1;                            -- (odd: being written)
    b.frame = b.frame + 1;
    b.t_index, b.t_dist, b.t_argb = t.index, t.dist, t.argb; put(b.t_text, t.text);
    if (k ~= nil) then b.track_index, b.track_dist, b.track_argb = k.index, k.dist, k.argb; put(b.track_text, k.text);
    else b.track_index, b.track_dist, b.track_argb = 0, 0, 0; put(b.track_text, ''); end
    b.flags = flags;
    b.seq = b.seq + 1;                            -- (even: whole)
    return true;
end

-- on unload: nothing left that looks current (frame stops; no target), then let go of it
function share.close()
    if (blk ~= nil) then
        share.write({ index = 0, dist = 0, argb = 0, text = '' }, nil, 0);
        ffi.C.UnmapViewOfFile(view); ffi.C.CloseHandle(map);   -- (the view: the block's pointer, volatile, is not a const void*)
    end
    blk, view, map = nil, nil, nil;
end

return share;
