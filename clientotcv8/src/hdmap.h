#ifndef HDMAP_H
#define HDMAP_H

#include "declarations.h"
#include <framework/graphics/declarations.h>
#include <framework/core/declarations.h>

#include <array>
#include <atomic>
#include <condition_variable>
#include <deque>
#include <list>
#include <map>
#include <memory>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <tuple>
#include <vector>

#define HDMAP_MAGIC 0x004D544Fu
#define HDMAP_VERSION 3
#define HDMAP_CHUNK_TILES 8
#define HDMAP_TILES_PER_CHUNK (HDMAP_CHUNK_TILES * HDMAP_CHUNK_TILES)
#define HDMAP_NATIVE_PX 64
#define HDMAP_LOD_COUNT 6

inline int hdmap_lod_tile_px(int lod) {
    switch (lod) {
        case 0: return 64;
        case 1: return 32;
        case 2: return 16;
        case 3: return 8;
        case 4: return 4;
        default: return 2;
    }
}

inline int hdmap_chunk_to_lod(float chunkPx) {
    if (chunkPx >= 256.f) return 0;
    if (chunkPx >= 128.f) return 1;
    if (chunkPx >= 64.f)  return 2;
    if (chunkPx >= 32.f)  return 3;
    if (chunkPx >= 16.f)  return 4;
    return 5;
}

inline int hdmap_lod_for_tile_px(int tilePx) {
    for (int lod = 0; lod < HDMAP_LOD_COUNT; ++lod) {
        if (hdmap_lod_tile_px(lod) <= tilePx)
            return lod;
    }
    return HDMAP_LOD_COUNT - 1;
}

struct HDMapChunkInfo
{
    int16_t cx = 0;
    int16_t cy = 0;
    uint8_t cz = 0;
    uint64_t offset = 0;
    uint32_t csize = 0;
    uint32_t usize = 0;
};

struct HDMapStackItem
{
    uint16_t id = 0;
    uint16_t count = 1;

    bool operator==(const HDMapStackItem& o) const { return id == o.id && count == o.count; }
    bool operator!=(const HDMapStackItem& o) const { return !(*this == o); }
};

using HDMapStack = std::vector<HDMapStackItem>;

class HDMap;

class HDMapChunk
{
public:
    explicit HDMapChunk(const HDMapChunkInfo& info) : m_info(info) {}

    bool loadTiles(const uint8_t* fileData, size_t fileSize);
    void fillFromGameMap();
    void unloadTiles();
    void syncFromGameMap();

    const TexturePtr& getTexture(HDMap* owner, int lod);
    TexturePtr getBestAvailableTexture(int preferredLod, int& outLod);
    bool buildLODIfNeeded(HDMap* owner, int lod);
    void markDirty();
    void dropTextures();
    void setTileStack(int localX, int localY, HDMapStack stack);

    HDMapStack getStackCopy(int localX, int localY) const;

    bool hasTiles() const {
        std::lock_guard<std::mutex> lk(m_mutex);
        return m_tilesLoaded;
    }
    bool hasAnyTexture() const {
        std::lock_guard<std::mutex> lk(m_mutex);
        for (auto& t : m_lodTextures) if (t) return true;
        return false;
    }
    bool hasLOD(int lod) const {
        std::lock_guard<std::mutex> lk(m_mutex);
        return lod >= 0 && lod < HDMAP_LOD_COUNT && m_lodTextures[lod] != nullptr;
    }
    bool isLodStale(int lod) const {
        std::lock_guard<std::mutex> lk(m_mutex);
        return lod >= 0 && lod < HDMAP_LOD_COUNT && m_lodStale[lod];
    }
    const HDMapChunkInfo& getInfo() const { return m_info; }

private:
    void renderLOD(HDMap* owner, int lod);

    HDMapChunkInfo m_info;
    bool m_tilesLoaded = false;
    std::array<HDMapStack, HDMAP_TILES_PER_CHUNK> m_tiles;
    std::array<TexturePtr, HDMAP_LOD_COUNT> m_lodTextures;
    std::array<bool, HDMAP_LOD_COUNT> m_lodBuilding{};
    std::array<bool, HDMAP_LOD_COUNT> m_lodStale{};
    uint64_t m_dirtyAt = 0;
    mutable std::mutex m_mutex;
};

using HDMapChunkPtr = std::shared_ptr<HDMapChunk>;

class HDMap
{
public:
    void init();
    void terminate();

    bool load(const std::string& filePath);
    void clean();
    void pauseBaking();
    void resumeBaking();
    void onGameEnd();

    void draw(const Rect& screenRect, const Position& mapCenter, float scale,
              const Color& tint = Color::white, bool applyMarkFilter = false);

    void setBackgroundFill(bool enable) { m_backgroundFill = enable; }
    bool getBackgroundFill() { return m_backgroundFill; }

    void setMinScale(float s) { m_minScale = s; }
    float getMinScale() { return m_minScale; }

    void setMaxRendersPerFrame(int n) { m_maxRendersPerFrameCompat = n; }
    int getMaxRendersPerFrame() { return m_maxRendersPerFrameCompat; }

    void drawAsMapViewBackdrop(const Position& cameraPosition,
                               const Point& cameraScreenPos,
                               int tilesRadiusX, int tilesRadiusY);

    void onTileUpdate(const Position& pos);
    void keepPlayerAreaAlive(const Position& playerPos);
    void resyncLoadedChunks();
    int warmupTickAround(const Position& playerPos, int radius, int maxBuilds, int lod);

    bool isLoaded() { return m_loaded; }
    size_t getChunkCount() {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        return m_chunks.size();
    }

    void setEnabled(bool e);
    bool isEnabled() { return m_enabled.load(); }
    int getChunkTileSize() { return HDMAP_CHUNK_TILES; }
    int getNativePixelSize() { return HDMAP_NATIVE_PX; }
    int getFloors() { return m_floors; }

    void setMaxCachedTextures(int n) { m_maxCachedTextures = n; }
    int getCachedTextureCount() {
        std::lock_guard<std::mutex> lk(m_lruMutex);
        return (int)m_lru.size();
    }

    HDMapStack getStackAtCopy(int worldX, int worldY, int z);

    void enqueueBake(int z, int cx, int cy, int lod, bool highPriority);

private:
    bool readHeaderAndIndex(const std::string& path);
    HDMapChunkPtr findChunk(int cx, int cy, int z);
    HDMapChunkPtr getOrCreateChunk(int cx, int cy, int z);
    Rect calcMapRect(const Rect& screenRect, const Position& mapCenter, float scale);

    void touchLRU(const std::tuple<int,int,int>& key);
    void evictLRU();

    void startBakeThread();
    void stopBakeThread();
    void bakeWorker();
    void dropAllLodTextures();

    std::string m_filePath;
    bool m_loaded = false;
    int m_floors = 16;
    uint32_t m_chunkCount = 0;
    std::vector<uint8_t> m_fileBytes;
    mutable std::mutex m_chunksMutex;
    std::map<std::tuple<int, int, int>, HDMapChunkPtr> m_chunks;

    std::mutex m_lruMutex;
    std::list<std::tuple<int,int,int>> m_lru;
    std::map<std::tuple<int,int,int>, std::list<std::tuple<int,int,int>>::iterator> m_lruIters;
    int m_maxCachedTextures = 2048;
    bool m_backgroundFill = true;
    std::atomic<bool> m_enabled{false};
    float m_minScale = 2.0f;
    int m_playerKeepAliveRadius = 4;

    using BakeKey = std::tuple<int, int, int, int>;
    std::thread m_bakeThread;
    std::mutex m_bakeMutex;
    std::condition_variable m_bakeCv;
    std::deque<BakeKey> m_bakeQueueHi;
    std::deque<BakeKey> m_bakeQueueLo;
    std::set<BakeKey> m_bakeQueued;
    std::atomic<bool> m_bakeStop{false};
    size_t m_bakeMaxQueued = 256;
    int m_maxRendersPerFrameCompat = 6;
};

extern HDMap g_hdmap;

#endif
