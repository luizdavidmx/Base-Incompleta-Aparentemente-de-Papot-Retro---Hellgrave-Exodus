#include "hdmap.h"
#include "minimap.h"
#include "thingtypemanager.h"
#include "thingtype.h"
#include "itemtype.h"
#include "spritemanager.h"
#include "map.h"
#include "tile.h"
#include "item.h"
#include "game.h"

#include <framework/graphics/image.h>
#include <framework/graphics/texture.h>
#include <framework/graphics/painter.h>
#include <framework/graphics/drawqueue.h>
#include <framework/core/resourcemanager.h>
#include <framework/core/filestream.h>
#include <framework/core/logger.h>
#include <framework/core/clock.h>
#include <framework/stdext/format.h>

#include <zlib.h>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>

HDMap g_hdmap;

namespace {

void blitSpriteScaled(const ImagePtr& canvas, const ImagePtr& sprite,
                      int destX, int destY, int destW, int destH)
{
    if (!canvas || !sprite || destW <= 0 || destH <= 0) return;
    const int cw = canvas->getWidth();
    const int ch = canvas->getHeight();
    const int sw = sprite->getWidth();
    const int sh = sprite->getHeight();

    if (destX >= cw || destY >= ch) return;
    if (destX + destW <= 0 || destY + destH <= 0) return;

    int dx0 = std::max(0, -destX);
    int dy0 = std::max(0, -destY);
    int dx1 = std::min(destW, cw - destX);
    int dy1 = std::min(destH, ch - destY);

    if (dx0 >= dx1 || dy0 >= dy1) return;

    uint8* cPix = canvas->getPixelData();
    const uint8* sPix = sprite->getPixelData();

    if (destW >= sw && destH >= sh) {
        for (int dy = dy0; dy < dy1; ++dy) {
            int sy = (dy * sh) / destH;
            for (int dx = dx0; dx < dx1; ++dx) {
                int sx = (dx * sw) / destW;
                const int sIdx = (sy * sw + sx) * 4;
                const uint8 a = sPix[sIdx + 3];
                if (a == 0) continue;
                const int cIdx = ((destY + dy) * cw + (destX + dx)) * 4;
                cPix[cIdx + 0] = sPix[sIdx + 0];
                cPix[cIdx + 1] = sPix[sIdx + 1];
                cPix[cIdx + 2] = sPix[sIdx + 2];
                cPix[cIdx + 3] = a;
            }
        }
        return;
    }

    for (int dy = dy0; dy < dy1; ++dy) {
        int sy0 = (dy * sh) / destH;
        int sy1 = ((dy + 1) * sh) / destH;
        if (sy1 <= sy0) sy1 = sy0 + 1;

        for (int dx = dx0; dx < dx1; ++dx) {
            int sx0 = (dx * sw) / destW;
            int sx1 = ((dx + 1) * sw) / destW;
            if (sx1 <= sx0) sx1 = sx0 + 1;

            uint32_t rSum = 0, gSum = 0, bSum = 0, aSum = 0;

            for (int sy = sy0; sy < sy1; ++sy) {
                for (int sx = sx0; sx < sx1; ++sx) {
                    const int sIdx = (sy * sw + sx) * 4;
                    uint8 a = sPix[sIdx + 3];
                    if (a == 0) continue;
                    rSum += sPix[sIdx + 0] * a;
                    gSum += sPix[sIdx + 1] * a;
                    bSum += sPix[sIdx + 2] * a;
                    aSum += a;
                }
            }

            if (aSum == 0) continue;

            const int cIdx = ((destY + dy) * cw + (destX + dx)) * 4;
            cPix[cIdx + 0] = static_cast<uint8>(rSum / aSum);
            cPix[cIdx + 1] = static_cast<uint8>(gSum / aSum);
            cPix[cIdx + 2] = static_cast<uint8>(bSum / aSum);
            cPix[cIdx + 3] = 255;
        }
    }
}

// Same 4x2 count thresholds as Item::calculatePatterns.
void applyStackablePattern(const ThingTypePtr& tt, int count, int& patX, int& patY)
{
    if (!tt || !tt->isStackable() || tt->getNumPatternX() != 4 || tt->getNumPatternY() != 2)
        return;
    if (count <= 0) {
        patX = 0;
        patY = 0;
    } else if (count < 5) {
        patX = count - 1;
        patY = 0;
    } else if (count < 10) {
        patX = 0;
        patY = 1;
    } else if (count < 25) {
        patX = 1;
        patY = 1;
    } else if (count < 50) {
        patX = 2;
        patY = 1;
    } else {
        patX = 3;
        patY = 1;
    }
}

HDMapStack collectLiveStack(const TilePtr& tile)
{
    HDMapStack stack;
    if (!tile)
        return stack;
    for (const ThingPtr& thing : tile->getThings()) {
        if (!thing || thing->isCreature() || !thing->isItem())
            continue;
        ItemPtr item = thing->static_self_cast<Item>();
        if (!item)
            continue;
        uint16_t count = 1;
        if (item->isStackable() || item->isChargeable() || item->isSplash() || item->isFluidContainer())
            count = static_cast<uint16_t>(std::max(0, item->getCountOrSubType()));
        stack.push_back({ static_cast<uint16_t>(item->getId()), count });
    }
    return stack;
}

void drawSpritesAt(const ImagePtr& canvas, uint16_t client_id, uint16_t countOrSubType,
                   int destX, int destY, int tilePx,
                   int worldX, int worldY, int worldZ,
                   int& elevation, bool forceSD)
{
    if (client_id == 0) return;

    const ThingTypePtr& tt = g_things.getThingType(client_id, ThingCategoryItem);
    if (!tt || tt->isNull()) return;

    int patX = tt->getNumPatternX() > 0 ? worldX % tt->getNumPatternX() : 0;
    int patY = tt->getNumPatternY() > 0 ? worldY % tt->getNumPatternY() : 0;
    int patZ = tt->getNumPatternZ() > 0 ? worldZ % tt->getNumPatternZ() : 0;

    const bool needsLivePattern = tt->isStackable() || tt->isSplash() || tt->isFluidContainer() || tt->isHangable();
    bool usedLive = false;
    if (needsLivePattern) {
        if (const TilePtr& liveTile = g_map.getTile(Position(worldX, worldY, worldZ))) {
            for (const ThingPtr& t : liveTile->getThings()) {
                if (t && t->isItem() && t->getId() == client_id) {
                    if (ItemPtr it = t->static_self_cast<Item>()) {
                        int px = 0, py = 0, pz = 0;
                        it->calculatePatterns(px, py, pz);
                        patX = px;
                        patY = py;
                        patZ = pz;
                        usedLive = true;
                    }
                    break;
                }
            }
        }
    }
    if (!usedLive)
        applyStackablePattern(tt, static_cast<int>(countOrSubType), patX, patY);

    const int w = tt->getWidth();
    const int h = tt->getHeight();
    const int layers = tt->getLayers();

    const auto& spriteIdxList = tt->getSprites();

    const float scale = static_cast<float>(tilePx) / 32.0f;
    const int elevPx = (tt->isOnTop() ? 0 : static_cast<int>(elevation * scale));
    const int offsetX = elevPx + static_cast<int>(tt->getRawDisplacement().x * scale);
    const int offsetY = elevPx + static_cast<int>(tt->getRawDisplacement().y * scale);

    const int npZ = std::max(1, tt->getNumPatternZ());
    const int npY = std::max(1, tt->getNumPatternY());
    const int npX = std::max(1, tt->getNumPatternX());

    for (int layer = 0; layer < layers; ++layer) {
        for (int hh = 0; hh < h; ++hh) {
            for (int ww = 0; ww < w; ++ww) {
                uint32_t idx = (((((0 * npZ + patZ) * npY + patY) * npX + patX) * layers + layer) * h + hh) * w + ww;
                if (idx >= spriteIdxList.size()) continue;
                int spriteId = spriteIdxList[idx];
                if (spriteId <= 0) continue;
                ImagePtr sprite = g_sprites.getSpriteImage(spriteId, forceSD);
                if (!sprite) continue;
                int sx = destX - ww * tilePx - offsetX;
                int sy = destY - hh * tilePx - offsetY;
                blitSpriteScaled(canvas, sprite, sx, sy, tilePx, tilePx);
            }
        }
    }

    if (tt->hasElevation() && !tt->isOnTop()) {
        elevation = std::min(elevation + tt->getRawElevation(), 24);
    }
}

ThingTypePtr lookupThingType(uint16_t client_id)
{
    if (client_id == 0) return ThingTypePtr();
    const ThingTypePtr& tt = g_things.getThingType(client_id, ThingCategoryItem);
    if (!tt || tt->isNull()) return ThingTypePtr();
    return tt;
}

}

void HDMapChunk::fillFromGameMap()
{
    const int baseX = m_info.cx * HDMAP_CHUNK_TILES;
    const int baseY = m_info.cy * HDMAP_CHUNK_TILES;
    const int z = m_info.cz;

    std::array<HDMapStack, HDMAP_TILES_PER_CHUNK> snapshot;
    for (int ty = 0; ty < HDMAP_CHUNK_TILES; ++ty) {
        for (int tx = 0; tx < HDMAP_CHUNK_TILES; ++tx) {
            Position pos(baseX + tx, baseY + ty, z);
            snapshot[ty * HDMAP_CHUNK_TILES + tx] = collectLiveStack(g_map.getTile(pos));
        }
    }

    {
        std::lock_guard<std::mutex> lk(m_mutex);
        m_tiles = std::move(snapshot);
        m_tilesLoaded = true;
        m_dirtyAt = g_clock.millis();
    }
}

bool HDMapChunk::loadTiles(const uint8_t* fileData, size_t fileSize)
{
    {
        std::lock_guard<std::mutex> lk(m_mutex);
        if (m_tilesLoaded) return true;
    }
    if (!fileData || m_info.csize == 0 || m_info.usize == 0)
        return false;
    if (m_info.offset + m_info.csize > fileSize)
        return false;

    try {
        const uint8_t* src = fileData + m_info.offset;
        std::vector<uint8_t> raw(m_info.usize);
        if (m_info.csize == m_info.usize) {
            std::memcpy(raw.data(), src, m_info.usize);
        } else {
            uLongf destLen = m_info.usize;
            int ret = uncompress(raw.data(), &destLen, src, m_info.csize);
            if (ret != Z_OK || destLen != m_info.usize)
                return false;
        }

        std::array<HDMapStack, HDMAP_TILES_PER_CHUNK> loaded;
        size_t p = 0;
        for (int i = 0; i < HDMAP_TILES_PER_CHUNK; ++i) {
            if (p >= raw.size())
                return false;
            uint8_t n = raw[p++];
            HDMapStack stack;
            stack.reserve(n);
            for (int k = 0; k < n; ++k) {
                if (p + 2 > raw.size())
                    return false;
                uint16_t sid = static_cast<uint16_t>(raw[p] | (raw[p + 1] << 8));
                p += 2;
                stack.push_back({ sid, 1 });
            }
            loaded[i] = std::move(stack);
        }

        {
            std::lock_guard<std::mutex> lk(m_mutex);
            m_tiles = std::move(loaded);
            m_tilesLoaded = true;
        }
        syncFromGameMap();
        return true;
    } catch (std::exception&) {
        return false;
    }
}

void HDMapChunk::syncFromGameMap()
{
    const int baseX = m_info.cx * HDMAP_CHUNK_TILES;
    const int baseY = m_info.cy * HDMAP_CHUNK_TILES;
    const int z = m_info.cz;

    std::array<HDMapStack, HDMAP_TILES_PER_CHUNK> snapshot;
    bool anyDiff = false;

    {
        std::lock_guard<std::mutex> lk(m_mutex);
        if (!m_tilesLoaded) return;
        snapshot = m_tiles;
    }

    for (int ty = 0; ty < HDMAP_CHUNK_TILES; ++ty) {
        for (int tx = 0; tx < HDMAP_CHUNK_TILES; ++tx) {
            Position pos(baseX + tx, baseY + ty, z);
            const TilePtr& tile = g_map.getTile(pos);
            if (!tile) continue;

            HDMapStack stack = collectLiveStack(tile);
            auto& current = snapshot[ty * HDMAP_CHUNK_TILES + tx];
            if (current != stack) {
                current = std::move(stack);
                anyDiff = true;
            }
        }
    }

    if (anyDiff) {
        std::lock_guard<std::mutex> lk(m_mutex);
        m_tiles = std::move(snapshot);
        m_dirtyAt = g_clock.millis();
    }
}

void HDMapChunk::unloadTiles()
{
    std::lock_guard<std::mutex> lk(m_mutex);
    for (auto& s : m_tiles) s.clear();
    m_tilesLoaded = false;
    for (auto& t : m_lodTextures) t.reset();
    for (auto& s : m_lodStale) s = false;
}

void HDMapChunk::markDirty()
{
    std::lock_guard<std::mutex> lk(m_mutex);
    for (int l = 0; l < HDMAP_LOD_COUNT; ++l)
        if (m_lodTextures[l]) m_lodStale[l] = true;
}

void HDMapChunk::dropTextures()
{
    std::lock_guard<std::mutex> lk(m_mutex);
    for (auto& t : m_lodTextures) t.reset();
    for (auto& b : m_lodBuilding) b = false;
    for (auto& s : m_lodStale) s = false;
}

void HDMapChunk::setTileStack(int localX, int localY, HDMapStack stack)
{
    if (localX < 0 || localX >= HDMAP_CHUNK_TILES) return;
    if (localY < 0 || localY >= HDMAP_CHUNK_TILES) return;
    std::lock_guard<std::mutex> lk(m_mutex);
    auto& current = m_tiles[localY * HDMAP_CHUNK_TILES + localX];
    if (current == stack) return;
    current = std::move(stack);
    m_dirtyAt = g_clock.millis();
}

HDMapStack HDMapChunk::getStackCopy(int localX, int localY) const
{
    if (localX < 0 || localX >= HDMAP_CHUNK_TILES) return {};
    if (localY < 0 || localY >= HDMAP_CHUNK_TILES) return {};
    std::lock_guard<std::mutex> lk(m_mutex);
    if (!m_tilesLoaded) return {};
    return m_tiles[localY * HDMAP_CHUNK_TILES + localX];
}

const TexturePtr& HDMapChunk::getTexture(HDMap* owner, int lod)
{
    if (lod < 0) lod = 0;
    if (lod >= HDMAP_LOD_COUNT) lod = HDMAP_LOD_COUNT - 1;

    {
        std::lock_guard<std::mutex> lk(m_mutex);
        if (m_dirtyAt && (g_clock.millis() - m_dirtyAt) >= 300) {
            for (int l = 0; l < HDMAP_LOD_COUNT; ++l)
                if (m_lodTextures[l]) m_lodStale[l] = true;
            m_dirtyAt = 0;
        }
        if ((m_lodTextures[lod] && !m_lodStale[lod]) || !m_tilesLoaded)
            return m_lodTextures[lod];
    }
    renderLOD(owner, lod);
    std::lock_guard<std::mutex> lk(m_mutex);
    return m_lodTextures[lod];
}

TexturePtr HDMapChunk::getBestAvailableTexture(int preferredLod, int& outLod)
{
    std::lock_guard<std::mutex> lk(m_mutex);
    if (m_dirtyAt && (g_clock.millis() - m_dirtyAt) >= 300) {
        for (int l = 0; l < HDMAP_LOD_COUNT; ++l)
            if (m_lodTextures[l]) m_lodStale[l] = true;
        m_dirtyAt = 0;
    }
    if (preferredLod < 0) preferredLod = 0;
    if (preferredLod >= HDMAP_LOD_COUNT) preferredLod = HDMAP_LOD_COUNT - 1;
    if (m_lodTextures[preferredLod]) {
        outLod = preferredLod;
        return m_lodTextures[preferredLod];
    }
    for (int l = preferredLod + 1; l < HDMAP_LOD_COUNT; ++l) {
        if (m_lodTextures[l]) { outLod = l; return m_lodTextures[l]; }
    }
    for (int l = preferredLod - 1; l >= 0; --l) {
        if (m_lodTextures[l]) { outLod = l; return m_lodTextures[l]; }
    }
    outLod = -1;
    return TexturePtr();
}

bool HDMapChunk::buildLODIfNeeded(HDMap* owner, int lod)
{
    if (lod < 0) lod = 0;
    if (lod >= HDMAP_LOD_COUNT) lod = HDMAP_LOD_COUNT - 1;
    {
        std::lock_guard<std::mutex> lk(m_mutex);
        if (m_lodTextures[lod] && !m_lodStale[lod]) return false;
        if (!m_tilesLoaded) return false;
        if (m_lodBuilding[lod]) return false;
        m_lodBuilding[lod] = true;
    }
    renderLOD(owner, lod);
    std::lock_guard<std::mutex> lk(m_mutex);
    m_lodBuilding[lod] = false;
    return m_lodTextures[lod] != nullptr;
}

void HDMapChunk::renderLOD(HDMap* owner, int lod)
{
    const int tilePx = hdmap_lod_tile_px(lod);
    const int innerDim = HDMAP_CHUNK_TILES * tilePx;
    ImagePtr canvas(new Image(Size(innerDim, innerDim)));
    std::memset(canvas->getPixelData(), 0, innerDim * innerDim * 4);

    struct StackedItem { uint16_t sid; uint16_t count; ThingTypePtr tt; };

    const int worldBaseX = m_info.cx * HDMAP_CHUNK_TILES;
    const int worldBaseY = m_info.cy * HDMAP_CHUNK_TILES;
    const int worldZ = m_info.cz;
    const int margin = 2;
    const bool forceSD = tilePx <= 32;

    std::array<HDMapStack, HDMAP_TILES_PER_CHUNK> tilesSnapshot;
    {
        std::lock_guard<std::mutex> lk(m_mutex);
        if (!m_tilesLoaded) return;
        tilesSnapshot = m_tiles;
    }

    for (int dy = 0; dy < HDMAP_CHUNK_TILES + margin; ++dy) {
        for (int dx = 0; dx < HDMAP_CHUNK_TILES + margin; ++dx) {
            const int worldX = worldBaseX + dx;
            const int worldY = worldBaseY + dy;

            HDMapStack stack;
            if (dx < HDMAP_CHUNK_TILES && dy < HDMAP_CHUNK_TILES) {
                stack = tilesSnapshot[dy * HDMAP_CHUNK_TILES + dx];
            } else if (owner) {
                stack = owner->getStackAtCopy(worldX, worldY, worldZ);
            }
            if (stack.empty()) continue;

            const int destX = dx * tilePx;
            const int destY = dy * tilePx;

            std::vector<StackedItem> grounds, bottoms, items, tops;
            for (const HDMapStackItem& entry : stack) {
                ThingTypePtr tt = lookupThingType(entry.id);
                if (!tt) continue;
                StackedItem si{ entry.id, entry.count, tt };
                if (tt->isGround() || tt->isGroundBorder())
                    grounds.push_back(si);
                else if (tt->isOnBottom())
                    bottoms.push_back(si);
                else if (tt->isOnTop())
                    tops.push_back(si);
                else
                    items.push_back(si);
            }

            int elevation = 0;
            for (auto& si : grounds)
                drawSpritesAt(canvas, si.sid, si.count, destX, destY, tilePx, worldX, worldY, worldZ, elevation, forceSD);
            for (auto& si : bottoms)
                drawSpritesAt(canvas, si.sid, si.count, destX, destY, tilePx, worldX, worldY, worldZ, elevation, forceSD);
            for (auto it = items.rbegin(); it != items.rend(); ++it)
                drawSpritesAt(canvas, it->sid, it->count, destX, destY, tilePx, worldX, worldY, worldZ, elevation, forceSD);
            for (auto& si : tops)
                drawSpritesAt(canvas, si.sid, si.count, destX, destY, tilePx, worldX, worldY, worldZ, elevation, forceSD);
        }
    }

    TexturePtr tex(new Texture(canvas));
    if (tex) {
        tex->setSmooth(false);
        tex->setCanCache(false);
        tex->setRepeat(false);
    }
    {
        std::lock_guard<std::mutex> lk(m_mutex);
        m_lodTextures[lod] = std::move(tex);
        m_lodStale[lod] = false;
    }
}

void HDMap::init()
{
}

void HDMap::terminate()
{
    m_enabled = false;
    stopBakeThread();
    clean();
}

void HDMap::pauseBaking()
{
    stopBakeThread();
    std::lock_guard<std::mutex> lk(m_bakeMutex);
    m_bakeQueueHi.clear();
    m_bakeQueueLo.clear();
    m_bakeQueued.clear();
}

void HDMap::resumeBaking()
{
    if (!m_enabled.load())
        return;
    startBakeThread();
}

void HDMap::setEnabled(bool e)
{
    m_enabled = e;
    if (e) {
        m_loaded = true;
        resumeBaking();
    } else {
        pauseBaking();
    }
}

void HDMap::dropAllLodTextures()
{
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        for (auto& kv : m_chunks) {
            if (kv.second)
                kv.second->dropTextures();
        }
    }
    std::lock_guard<std::mutex> lk(m_lruMutex);
    m_lru.clear();
    m_lruIters.clear();
}

void HDMap::onGameEnd()
{
    pauseBaking();
    std::vector<HDMapChunkPtr> snapshot;
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        snapshot.reserve(m_chunks.size());
        for (auto& kv : m_chunks) {
            if (kv.second)
                snapshot.push_back(kv.second);
        }
    }
    for (auto& chunk : snapshot)
        chunk->unloadTiles();
    {
        std::lock_guard<std::mutex> lk(m_lruMutex);
        m_lru.clear();
        m_lruIters.clear();
    }
}

void HDMap::clean()
{
    pauseBaking();
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        m_chunks.clear();
    }
    {
        std::lock_guard<std::mutex> lk(m_lruMutex);
        m_lru.clear();
        m_lruIters.clear();
    }
    m_loaded = false;
    m_chunkCount = 0;
    m_filePath.clear();
    m_fileBytes.clear();
    m_fileBytes.shrink_to_fit();
}

void HDMap::startBakeThread()
{
    if (m_bakeThread.joinable()) return;
    m_bakeStop = false;
    m_bakeThread = std::thread(&HDMap::bakeWorker, this);
}

void HDMap::stopBakeThread()
{
    if (!m_bakeThread.joinable()) return;
    m_bakeStop = true;
    m_bakeCv.notify_all();
    m_bakeThread.join();
}

void HDMap::bakeWorker()
{
    while (!m_bakeStop) {
        BakeKey job;
        {
            std::unique_lock<std::mutex> lk(m_bakeMutex);
            m_bakeCv.wait(lk, [this] {
                return m_bakeStop || !m_bakeQueueHi.empty() || !m_bakeQueueLo.empty();
            });
            if (m_bakeStop) break;
            if (!m_bakeQueueHi.empty()) {
                job = m_bakeQueueHi.front();
                m_bakeQueueHi.pop_front();
            } else {
                job = m_bakeQueueLo.front();
                m_bakeQueueLo.pop_front();
            }
            m_bakeQueued.erase(job);
        }

        const int z   = std::get<0>(job);
        const int cx  = std::get<1>(job);
        const int cy  = std::get<2>(job);
        const int lod = std::get<3>(job);

        HDMapChunkPtr chunk;
        {
            std::lock_guard<std::mutex> lk(m_chunksMutex);
            auto it = m_chunks.find(std::make_tuple(z, cx, cy));
            if (it != m_chunks.end()) chunk = it->second;
        }
        if (!chunk) continue;
        if (!m_enabled.load() || !g_sprites.isLoaded())
            continue;

        if (!chunk->hasTiles()) {
            if (!chunk->loadTiles(m_fileBytes.data(), m_fileBytes.size()))
                continue;
        }
        chunk->buildLODIfNeeded(this, lod);
    }
}

void HDMap::enqueueBake(int z, int cx, int cy, int lod, bool highPriority)
{
    BakeKey key = std::make_tuple(z, cx, cy, lod);
    {
        std::lock_guard<std::mutex> lk(m_bakeMutex);
        if (m_bakeQueued.find(key) != m_bakeQueued.end()) return;
        auto& q = highPriority ? m_bakeQueueHi : m_bakeQueueLo;
        if (q.size() + m_bakeQueued.size() >= m_bakeMaxQueued) {
            if (!m_bakeQueueLo.empty()) {
                m_bakeQueued.erase(m_bakeQueueLo.front());
                m_bakeQueueLo.pop_front();
            } else if (!m_bakeQueueHi.empty()) {
                m_bakeQueued.erase(m_bakeQueueHi.front());
                m_bakeQueueHi.pop_front();
            }
        }
        q.push_back(key);
        m_bakeQueued.insert(key);
    }
    m_bakeCv.notify_one();
}

bool HDMap::load(const std::string& filePath)
{
    pauseBaking();
    clean();
    m_filePath = filePath;
    if (!readHeaderAndIndex(filePath)) {
        clean();
        resumeBaking();
        return false;
    }
    m_loaded = true;
    resumeBaking();
    return true;
}

bool HDMap::readHeaderAndIndex(const std::string& path)
{
    try {
        std::string contents = g_resources.readFileContents(path);
        if (contents.size() < 32) {
            g_logger.error(stdext::format("HDMap: file too small %s", path));
            return false;
        }
        m_fileBytes.assign(contents.begin(), contents.end());
        const uint8_t* d = m_fileBytes.data();
        const size_t total = m_fileBytes.size();

        if (d[0] != 'O' || d[1] != 'T' || d[2] != 'M' || d[3] != 0) {
            g_logger.error(stdext::format("HDMap: bad magic in %s", path));
            return false;
        }

        uint32_t version;
        std::memcpy(&version, d + 4, 4);
        if (version != HDMAP_VERSION) {
            g_logger.error(stdext::format("HDMap: unsupported version %u", version));
            return false;
        }

        uint8_t chunkTiles = d[12];
        m_floors = d[13];
        std::memcpy(&m_chunkCount, d + 16, 4);
        uint64_t indexOffset;
        std::memcpy(&indexOffset, d + 20, 8);

        if (chunkTiles != HDMAP_CHUNK_TILES) {
            g_logger.error(stdext::format("HDMap: chunk size %d not supported (expected %d)", (int)chunkTiles, HDMAP_CHUNK_TILES));
            return false;
        }

        if (indexOffset + (size_t)m_chunkCount * 21 > total) {
            g_logger.error("HDMap: truncated index");
            return false;
        }

        {
            std::lock_guard<std::mutex> lk(m_chunksMutex);
            size_t p = static_cast<size_t>(indexOffset);
            for (uint32_t i = 0; i < m_chunkCount; ++i) {
                HDMapChunkInfo info;
                std::memcpy(&info.cx, d + p, 2); p += 2;
                std::memcpy(&info.cy, d + p, 2); p += 2;
                info.cz = d[p]; p += 1;
                std::memcpy(&info.offset, d + p, 8); p += 8;
                std::memcpy(&info.csize, d + p, 4); p += 4;
                std::memcpy(&info.usize, d + p, 4); p += 4;
                auto key = std::make_tuple((int)info.cz, (int)info.cx, (int)info.cy);
                m_chunks[key] = std::make_shared<HDMapChunk>(info);
            }
        }

        return true;
    } catch (std::exception& e) {
        g_logger.error(stdext::format("HDMap header/index read failed: %s", e.what()));
        return false;
    }
}

HDMapChunkPtr HDMap::findChunk(int cx, int cy, int z)
{
    std::lock_guard<std::mutex> lk(m_chunksMutex);
    auto it = m_chunks.find(std::make_tuple(z, cx, cy));
    if (it == m_chunks.end())
        return nullptr;
    return it->second;
}

HDMapChunkPtr HDMap::getOrCreateChunk(int cx, int cy, int z)
{
    auto key = std::make_tuple(z, cx, cy);
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        auto it = m_chunks.find(key);
        if (it != m_chunks.end())
            return it->second;
        HDMapChunkInfo info;
        info.cx = static_cast<int16_t>(cx);
        info.cy = static_cast<int16_t>(cy);
        info.cz = static_cast<uint8_t>(z);
        auto chunk = std::make_shared<HDMapChunk>(info);
        m_chunks[key] = chunk;
        return chunk;
    }
}

HDMapStack HDMap::getStackAtCopy(int worldX, int worldY, int z)
{
    if (worldX < 0 || worldY < 0) return {};
    int cx = worldX / HDMAP_CHUNK_TILES;
    int cy = worldY / HDMAP_CHUNK_TILES;
    HDMapChunkPtr chunk;
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        auto it = m_chunks.find(std::make_tuple(z, cx, cy));
        if (it == m_chunks.end()) return {};
        chunk = it->second;
    }
    if (!chunk) return {};
    if (!chunk->hasTiles()) {
        if (!chunk->loadTiles(m_fileBytes.data(), m_fileBytes.size())) return {};
    }
    int localX = worldX - cx * HDMAP_CHUNK_TILES;
    int localY = worldY - cy * HDMAP_CHUNK_TILES;
    return chunk->getStackCopy(localX, localY);
}

void HDMap::touchLRU(const std::tuple<int,int,int>& key)
{
    HDMapChunkPtr toUnload;
    {
        std::lock_guard<std::mutex> lk(m_lruMutex);
        auto it = m_lruIters.find(key);
        if (it != m_lruIters.end()) {
            m_lru.erase(it->second);
            m_lruIters.erase(it);
        }
        m_lru.push_front(key);
        m_lruIters[key] = m_lru.begin();

        if ((int)m_lru.size() > m_maxCachedTextures) {
            auto& victim = m_lru.back();
            std::lock_guard<std::mutex> ck(m_chunksMutex);
            auto cit = m_chunks.find(victim);
            if (cit != m_chunks.end() && cit->second) {
                toUnload = cit->second;
            }
            m_lruIters.erase(victim);
            m_lru.pop_back();
        }
    }
    if (toUnload) toUnload->unloadTiles();
}

void HDMap::evictLRU()
{
    HDMapChunkPtr toUnload;
    for (;;) {
        {
            std::lock_guard<std::mutex> lk(m_lruMutex);
            if ((int)m_lru.size() <= m_maxCachedTextures) return;
            auto& key = m_lru.back();
            std::lock_guard<std::mutex> ck(m_chunksMutex);
            auto cit = m_chunks.find(key);
            if (cit != m_chunks.end() && cit->second) {
                toUnload = cit->second;
            }
            m_lruIters.erase(key);
            m_lru.pop_back();
        }
        if (toUnload) {
            toUnload->unloadTiles();
            toUnload.reset();
        }
    }
}

Rect HDMap::calcMapRect(const Rect& screenRect, const Position& mapCenter, float scale)
{
    int w = static_cast<int>(screenRect.width() / scale);
    int h = static_cast<int>(std::ceil(screenRect.height() / scale));
    Rect mapRect(0, 0, w, h);
    mapRect.moveCenter(Point(mapCenter.x, mapCenter.y));
    return mapRect;
}

void HDMap::draw(const Rect& screenRect, const Position& mapCenter, float scale, const Color& tint, bool applyMarkFilter)
{
    if (!m_enabled || !m_loaded || screenRect.isEmpty())
        return;

    if (m_backgroundFill)
        g_drawQueue->addFilledRect(screenRect, Color::black);

    if (!mapCenter.isMapPosition())
        return;

    size_t drawQueueStart = g_drawQueue->size();

    Rect mapRect = calcMapRect(screenRect, mapCenter, scale);
    const int chunkWorld = HDMAP_CHUNK_TILES;

    const float offX = (mapRect.width()  * scale - screenRect.width())  / 2.0f;
    const float offY = (mapRect.height() * scale - screenRect.height()) / 2.0f;

    int firstChunkX = (mapRect.left() / chunkWorld) * chunkWorld;
    int firstChunkY = (mapRect.top() / chunkWorld) * chunkWorld;
    if (mapRect.left() < 0 && mapRect.left() % chunkWorld != 0) firstChunkX -= chunkWorld;
    if (mapRect.top()  < 0 && mapRect.top()  % chunkWorld != 0) firstChunkY -= chunkWorld;

    firstChunkX -= chunkWorld;
    firstChunkY -= chunkWorld;

    const float startXf = screenRect.left() - (mapRect.left() - firstChunkX) * scale - offX;
    const float startYf = screenRect.top()  - (mapRect.top()  - firstChunkY) * scale - offY;

    float chunkPx = chunkWorld * scale;
    const int lod = hdmap_chunk_to_lod(chunkPx);

    const int playerZ = mapCenter.z;
    const int lowestFloor = (playerZ <= 7) ? 7 : playerZ;

    for (int z = lowestFloor; z >= playerZ; --z) {
        Color zTint = (z == playerZ) ? Color::white : Color(160, 160, 160, 255);

        const float floorStartXf = startXf + (z - playerZ) * scale;
        const float floorStartYf = startYf + (z - playerZ) * scale;

        for (int worldY = firstChunkY, row = 0; ; worldY += chunkWorld, ++row) {
            const int screenY  = static_cast<int>(std::floor(floorStartYf + row * chunkPx));
            const int screenY2 = static_cast<int>(std::floor(floorStartYf + (row + 1) * chunkPx));
            if (screenY >= screenRect.bottom()) break;
            if (worldY < 0 || worldY >= 65536) continue;
            for (int worldX = firstChunkX, col = 0; ; worldX += chunkWorld, ++col) {
                const int screenX  = static_cast<int>(std::floor(floorStartXf + col * chunkPx));
                const int screenX2 = static_cast<int>(std::floor(floorStartXf + (col + 1) * chunkPx));
                if (screenX >= screenRect.right()) break;
                if (worldX < 0 || worldX >= 65536) continue;

                int cx = worldX / chunkWorld;
                int cy = worldY / chunkWorld;
                HDMapChunkPtr chunk;
                {
                    std::lock_guard<std::mutex> lk(m_chunksMutex);
                    auto cit = m_chunks.find(std::make_tuple(z, cx, cy));
                    if (cit == m_chunks.end()) continue;
                    chunk = cit->second;
                }
                if (!chunk) continue;

                int gotLod = -1;
                TexturePtr tex = chunk->getBestAvailableTexture(lod, gotLod);
                if (!tex) {
                    enqueueBake(z, cx, cy, lod, true);
                    continue;
                }
                if (gotLod != lod || chunk->isLodStale(gotLod))
                    enqueueBake(z, cx, cy, lod, true);

                if (z == playerZ) touchLRU(std::make_tuple(z, cx, cy));

                const int dw = screenX2 - screenX;
                const int dh = screenY2 - screenY;
                if (dw <= 0 || dh <= 0) continue;
                Rect dest(screenX, screenY, dw + 1, dh + 1);
                g_drawQueue->addTexturedRect(dest, tex, Rect(0, 0, tex->getSize()), zTint);
            }
        }
    }

    (void)applyMarkFilter;
    g_drawQueue->setClip(drawQueueStart, screenRect);

    {
        const int margin = 2;
        const int cxStart = firstChunkX / chunkWorld - margin;
        const int cxEnd   = (firstChunkX / chunkWorld) + ((int)((screenRect.width()  / chunkPx)) + 1) + margin;
        const int cyStart = firstChunkY / chunkWorld - margin;
        const int cyEnd   = (firstChunkY / chunkWorld) + ((int)((screenRect.height() / chunkPx)) + 1) + margin;
        for (int cy = cyStart; cy <= cyEnd; ++cy) {
            for (int cx = cxStart; cx <= cxEnd; ++cx) {
                HDMapChunkPtr chunk;
                {
                    std::lock_guard<std::mutex> lk(m_chunksMutex);
                    auto cit = m_chunks.find(std::make_tuple((int)playerZ, cx, cy));
                    if (cit == m_chunks.end()) continue;
                    chunk = cit->second;
                }
                if (!chunk || chunk->hasLOD(lod)) continue;
                enqueueBake((int)playerZ, cx, cy, lod, /*highPriority=*/false);
            }
        }

        for (int dz = -1; dz <= 1; dz += 2) {
            int adjZ = (int)playerZ + dz;
            if (adjZ < 0 || adjZ > 15) continue;
            for (int cy = cyStart; cy <= cyEnd; ++cy) {
                for (int cx = cxStart; cx <= cxEnd; ++cx) {
                    HDMapChunkPtr chunk;
                    {
                        std::lock_guard<std::mutex> lk(m_chunksMutex);
                        auto cit = m_chunks.find(std::make_tuple(adjZ, cx, cy));
                        if (cit == m_chunks.end()) continue;
                        chunk = cit->second;
                    }
                    if (!chunk || chunk->hasLOD(lod)) continue;
                    enqueueBake(adjZ, cx, cy, lod, /*highPriority=*/false);
                }
            }
        }
    }
}

void HDMap::drawAsMapViewBackdrop(const Position& cameraPosition,
                                  const Point& cameraScreenPos,
                                  int tilesRadiusX, int tilesRadiusY)
{
    if (!m_enabled || !m_loaded) return;
    if (!cameraPosition.isMapPosition()) return;

    const int spriteSize = g_sprites.spriteSize();
    const int chunkPixels = HDMAP_CHUNK_TILES * spriteSize;

    const int minX = cameraPosition.x - tilesRadiusX;
    const int maxX = cameraPosition.x + tilesRadiusX;
    const int minY = cameraPosition.y - tilesRadiusY;
    const int maxY = cameraPosition.y + tilesRadiusY;

    auto floorDiv = [](int v, int d) {
        return (v >= 0) ? (v / d) : -(((-v) + d - 1) / d);
    };

    const int cxMin = floorDiv(minX, HDMAP_CHUNK_TILES);
    const int cxMax = floorDiv(maxX, HDMAP_CHUNK_TILES);
    const int cyMin = floorDiv(minY, HDMAP_CHUNK_TILES);
    const int cyMax = floorDiv(maxY, HDMAP_CHUNK_TILES);

    const int playerZ = cameraPosition.z;
    const int lowestFloor = (playerZ <= 7) ? 7 : playerZ;
    const int backdropLOD = hdmap_lod_for_tile_px(spriteSize);

    for (int z = lowestFloor; z >= playerZ; --z) {
        Color zTint = (z == playerZ) ? Color::white : Color(160, 160, 160, 255);

        const int floorShiftPx = (z - playerZ) * spriteSize;

        for (int cy = cyMin; cy <= cyMax; ++cy) {
            for (int cx = cxMin; cx <= cxMax; ++cx) {
                HDMapChunkPtr chunk;
                {
                    std::lock_guard<std::mutex> lk(m_chunksMutex);
                    auto cit = m_chunks.find(std::make_tuple(z, cx, cy));
                    if (cit == m_chunks.end()) continue;
                    chunk = cit->second;
                }
                if (!chunk) continue;

                int gotLod = -1;
                TexturePtr tex = chunk->getBestAvailableTexture(backdropLOD, gotLod);
                if (!tex) {
                    enqueueBake(z, cx, cy, backdropLOD, true);
                    continue;
                }
                if (gotLod != backdropLOD || chunk->isLodStale(gotLod))
                    enqueueBake(z, cx, cy, backdropLOD, true);

                if (z == playerZ) touchLRU(std::make_tuple(z, cx, cy));

                const int chunkWorldX = cx * HDMAP_CHUNK_TILES;
                const int chunkWorldY = cy * HDMAP_CHUNK_TILES;

                Point chunkScreenPos = cameraScreenPos
                    + Point((chunkWorldX - cameraPosition.x) * spriteSize + floorShiftPx,
                            (chunkWorldY - cameraPosition.y) * spriteSize + floorShiftPx);

                Rect dest(chunkScreenPos, Size(chunkPixels, chunkPixels));
                g_drawQueue->addTexturedRect(dest, tex, Rect(0, 0, tex->getSize()), zTint);
            }
        }
    }
}

void HDMap::keepPlayerAreaAlive(const Position& playerPos)
{
    if (!m_enabled || !m_loaded) return;
    if (!playerPos.isMapPosition()) return;
    int cxCenter = playerPos.x / HDMAP_CHUNK_TILES;
    int cyCenter = playerPos.y / HDMAP_CHUNK_TILES;
    int z = playerPos.z;
    for (int dy = -m_playerKeepAliveRadius; dy <= m_playerKeepAliveRadius; ++dy) {
        for (int dx = -m_playerKeepAliveRadius; dx <= m_playerKeepAliveRadius; ++dx) {
            auto key = std::make_tuple(z, cxCenter + dx, cyCenter + dy);
            HDMapChunkPtr chunk;
            {
                std::lock_guard<std::mutex> lk(m_chunksMutex);
                auto cit = m_chunks.find(key);
                if (cit == m_chunks.end()) continue;
                chunk = cit->second;
            }
            if (!chunk) continue;
            {
                std::lock_guard<std::mutex> lk(m_lruMutex);
                if (m_lruIters.find(key) == m_lruIters.end()) continue;
            }
            touchLRU(key);
        }
    }
}

void HDMap::resyncLoadedChunks()
{
    if (!m_loaded) return;
    std::vector<HDMapChunkPtr> snapshot;
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        snapshot.reserve(m_chunks.size());
        for (auto& kv : m_chunks) {
            if (kv.second) snapshot.push_back(kv.second);
        }
    }
    for (auto& chunk : snapshot) {
        if (chunk->hasTiles()) chunk->syncFromGameMap();
    }
}

int HDMap::warmupTickAround(const Position& playerPos, int radius, int maxBuilds, int lod)
{
    if (!m_loaded) return 0;
    if (!playerPos.isMapPosition()) return 0;
    if (maxBuilds <= 0) return 0;
    if (lod < 0) lod = 0;
    if (lod >= HDMAP_LOD_COUNT) lod = HDMAP_LOD_COUNT - 1;

    const int cxCenter = playerPos.x / HDMAP_CHUNK_TILES;
    const int cyCenter = playerPos.y / HDMAP_CHUNK_TILES;
    const int z = playerPos.z;

    int built = 0;
    for (int r = 0; r <= radius && built < maxBuilds; ++r) {
        for (int dy = -r; dy <= r && built < maxBuilds; ++dy) {
            for (int dx = -r; dx <= r && built < maxBuilds; ++dx) {
                if (std::max(std::abs(dx), std::abs(dy)) != r) continue;
                auto key = std::make_tuple(z, cxCenter + dx, cyCenter + dy);
                HDMapChunkPtr chunk;
                {
                    std::lock_guard<std::mutex> lk(m_chunksMutex);
                    auto cit = m_chunks.find(key);
                    if (cit == m_chunks.end()) continue;
                    chunk = cit->second;
                }
                if (!chunk) continue;
                if (chunk->hasLOD(lod)) continue;
                if (!chunk->hasTiles()) {
                    if (!chunk->loadTiles(m_fileBytes.data(), m_fileBytes.size())) continue;
                }
                if (chunk->buildLODIfNeeded(this, lod)) {
                    touchLRU(key);
                    ++built;
                }
            }
        }
    }
    return built;
}

void HDMap::onTileUpdate(const Position& pos)
{
    if (!m_enabled.load() || !m_loaded) return;
    if (!pos.isMapPosition()) return;

    int cx = pos.x / HDMAP_CHUNK_TILES;
    int cy = pos.y / HDMAP_CHUNK_TILES;
    HDMapChunkPtr chunk;
    {
        std::lock_guard<std::mutex> lk(m_chunksMutex);
        auto cit = m_chunks.find(std::make_tuple((int)pos.z, cx, cy));
        if (cit == m_chunks.end()) return;
        chunk = cit->second;
    }
    if (!chunk || !chunk->hasTiles()) return;

    const TilePtr& tile = g_map.getTile(pos);
    if (!tile)
        return;

    HDMapStack stack = collectLiveStack(tile);

    int localX = pos.x % HDMAP_CHUNK_TILES;
    int localY = pos.y % HDMAP_CHUNK_TILES;
    chunk->setTileStack(localX, localY, std::move(stack));
}

