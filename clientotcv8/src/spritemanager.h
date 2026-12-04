/*
 * Copyright (c) 2010-2017 OTClient <https://github.com/edubart/otclient>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#ifndef SPRITEMANAGER_H
#define SPRITEMANAGER_H

#include "const.h"
#include <framework/core/declarations.h>
#include <framework/graphics/declarations.h>
#include <mutex>
#include <unordered_map>

//@bindsingleton g_sprites
class SpriteManager
{
public:
    SpriteManager();

    void terminate();
    uint16 getSpriteSize() const { return m_spriteSize; }
    bool loadSpr(std::string file);
    void unload();

    void setModeOverride(int mode);
    int  getModeOverride() { return static_cast<int>(m_modeOverride); }
    bool hotSwap(int newMode);
    int  getXbrzScaleFactor() { return m_xbrzScaleFactor; }
    void setXbrzScaleFactor(int factor);
    int  getXbrzBleedMode() { return m_xbrzBleedMode; }
    void setXbrzBleedMode(int mode);
    int  getXbrzPostMode() { return m_xbrzPostMode; }
    void setXbrzPostMode(int mode);

#ifdef WITH_ENCRYPTION
    void saveSpr(std::string fileName);
    void saveSpr64(std::string fileName);
    void encryptSprites(std::string fileName);

#endif

    uint32 getSignature() { return m_signature; }
    int getSpritesCount() { return m_spritesCount; }

    ImagePtr getSpriteImage(int id);
    ImagePtr getSpriteImage(int id, bool forceSD);
    ImagePtr upscaleSdImage(const ImagePtr& sd);
    bool isLoaded() { return m_loaded; }

    int spriteSize() { return m_spriteSize; }
    float getOffsetFactor() const { return static_cast<float>(m_spriteSize) / 32.0f; }
    bool isHdMod() const { return m_isHdMod; }

private:
    enum class ModeOverride : uint8_t { Auto = 0, ForceSD = 1, ForceHD = 2 };

    bool loadCasualSpr(std::string file);
    bool loadCwmSpr(std::string file);

    ImagePtr getSpriteImageCasual(int id);
    ImagePtr getSpriteImageHd(int id);
    ImagePtr decodeRawSprite(int id);
    ImagePtr decodeRawSpriteLocked(int id);
    void unloadLocked();
    void invalidateHdCaches();
    void refreshMapViews();

    bool m_loaded = false;
    bool m_isHdMod = false;
    uint32 m_signature;
    int m_spritesCount;
    int m_spritesOffset;
    int m_spriteSize;
    FileStreamPtr m_spritesFile;
    std::vector<std::vector<uint8_t>> m_sprites;
    std::unordered_map<uint32, std::string> m_cachedData;
    std::string m_lastFile;
    ModeOverride m_modeOverride = ModeOverride::Auto;
    int m_xbrzScaleFactor = 2;
    int m_xbrzBleedMode = 0;
    int m_xbrzPostMode = 0;
    std::mutex m_decodeMutex;
    std::unordered_map<int, ImagePtr> m_hdSpriteCache;
};

extern SpriteManager g_sprites;

#endif
