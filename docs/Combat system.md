# Combat System
```
                  ┌──────────────────┐
                  │   COMBAT SYSTEM  │
                  └────────┬─────────┘
                           │
           ┌───────────────┼────────────────┐
           │               │                │
           ▼               ▼                ▼
     ┌───────────┐   ┌────────────┐   ┌───────────┐
     │ Damage    │   │ Combat     │   │ Death &   │
     │ Handling  │   │ State      │   │ Respawn   │
     └─────┬─────┘   └────────────┘   └───────────┘
           │
           ▼
     ┌──────────────┐
     │ Defenses     │
     ├──────────────┤
     │ Parry        │
     │ Block        │
     │ Defense      │
     │ Mitigation   │
     └──────┬───────┘
            │
            ▼
     ┌──────────────┐
     │ Aura System  │
     ├──────────────┤
     │ Buffs        │
     │ Debuffs      │
     │ Damage bonus │
     │ Pre-damage   │
     │ effects      │
     └──────────────┘
```
## Damage flowchart
```
                 ┌──────────────────┐
                 │   ATTACK / HIT   │
                 └────────┬─────────┘
                          │
                          ▼
                ┌───────────────────┐
                │ Can attacker hit? │
                │                   │
                │ - Not self        │
                │ - Target is mob   │
                │ - Target not      │
                │   invincible      │
                └────────┬──────────┘
                         │
                ┌────────┴─────────┐
                │                  │
              NO│                YES
                ▼                  ▼
        ┌──────────────┐  ┌──────────────────┐
        │ Attack denied│  │   Take damage    │
        └──────────────┘  └────────┬─────────┘
                                  │
                                  ▼
                         ┌──────────────────┐
                         │ Enter combat if  │
                         │ not already in it│
                         └────────┬─────────┘
                                  │
                                  ▼
                         ┌──────────────────┐
                         │ Update combat    │
                         │ timestamp        │
                         └────────┬─────────┘
                                  │
                                  ▼
                         ┌──────────────────┐
                         │ Physical damage? │
                         │ Check parry chance│
                         └────────┬─────────┘
                                  │
                     ┌────────────┴───────────┐
                     │                        │
                  PARRIED                  NOT PARRIED
                     │                        │
                     ▼                        ▼
              ┌─────────────┐        ┌────────────────┐
              │ Damage = 0  │        │ Check block    │
              │ Return      │        │ chance         │
              └─────────────┘        └───────┬────────┘
                                            │
                                 ┌──────────┴──────────┐
                                 │                     │
                               BLOCK                NO BLOCK
                                 │                     │
                                 ▼                     │
                         ┌──────────────────┐          │
                         │ Reduce damage    │          │
                         │ Physical: × 0.5  │          │
                         │ Magic: × 0.75    │          │
                         └────────┬─────────┘          │
                                  │                    │
                                  └──────────┬─────────┘
                                             ▼
                                  ┌──────────────────┐
                                  │ Aura pre-damage  │
                                  │ effects          │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Apply defense    │
                                  │ reduction        │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Roll critical    │
                                  │ chance           │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Round damage     │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Remove HP        │
                                  │ / Apply damage   │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Display damage   │
                                  │ effect           │
                                  └────────┬─────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ Check for death  │
                                  └────────┬─────────┘
                                           │
                              ┌────────────┴────────────┐
                              │                         │
                           ALIVE                      DEAD
                              │                         │
                              ▼                         ▼
                       ┌──────────────┐        ┌─────────────────┐
                       │ Finish damage│        │ Death handling  │
                       │ processing   │        │ + reward if     │
                       └──────────────┘        │ monster         │
                                               └─────────────────┘
```

## Death and Respawn flowchart
```
               ┌─────────────────────┐
               │    DEATH CHECK      │
               └──────────┬──────────┘
                          │
                          ▼
                  ┌──────────────┐
                  │ Is mob dead? │
                  └──────┬───────┘
                         │
                ┌────────┴────────┐
                │                 │
              NO│               YES
                │                 │
                ▼                 ▼
         ┌────────────┐   ┌──────────────────┐
         │ Continue   │   │ Set HP = 0       │
         │ gameplay   │   │ Mark dead        │
         └────────────┘   │ Move to null loc │
                          │ Leave combat     │
                          └────────┬─────────┘
                                   │
                                   ▼
                          ┌──────────────────┐
                          │ Wait respawn time│
                          └────────┬─────────┘
                                   │
                                   ▼
                          ┌──────────────────┐
                          │ Is this a player? │
                          └────────┬─────────┘
                                   │
                      ┌────────────┴──────────┐
                      │                       │
                     YES                     NO
                      │                       │
                      ▼                       ▼
             ┌────────────────┐    ┌─────────────────┐
             │ Find spawn     │    │ Has home_loc?   │
             │ location based │    └────────┬────────┘
             │ on race        │             │
             └───────┬────────┘       ┌──────┴──────┐
                     │               │             │
                     ▼              YES            NO
             ┌────────────────┐     │             │
             │ Respawn enabled│     ▼             ▼
             │ (time != 0)?   │  ┌──────────┐  ┌───────────┐
             └───────┬────────┘  │ Respawn  │  │ No home   │
                     │           │ at home  │  │ location  │
               ┌─────┴─────┐     └──────────┘  └───────────┘
               │           │
              YES          NO
               │           │
               ▼           ▼
       ┌──────────────┐ ┌──────────────┐
       │ Restore HP   │ │ Do not       │
       │ Clear dead   │ │ respawn      │
       │ Set location │ │              │
       └──────────────┘ └──────────────┘
```
