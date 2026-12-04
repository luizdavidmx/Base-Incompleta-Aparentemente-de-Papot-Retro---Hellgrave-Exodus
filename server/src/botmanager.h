#ifndef FS_BOTMANAGER_H
#define FS_BOTMANAGER_H

#include <vector>
#include "monster.h"

class BotManager
{
public:
    void init();
    void spawnLoop();
    void onThink(uint32_t);

private:
    std::vector<Monster*> bots;
};

#endif
