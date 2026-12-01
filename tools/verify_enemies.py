import os

ENEMIES = ['zombie_new', 'skeleton_new', 'vampire_new', 'demon_new']
ANIMS = ['idle', 'walk', 'run', 'attack', 'hurt', 'death', 'defend', 'jump']

all_ok = True
for enemy in ENEMIES:
    tres_path = os.path.join('Assets', 'enemies', enemy, 'frames.tres')
    if not os.path.exists(tres_path):
        print('MISSING tres: ' + tres_path)
        all_ok = False
        continue

    with open(tres_path, 'r', encoding='utf-8') as f:
        content = f.read()

    frame_count = content.count('[ext_resource')
    anim_counts = {}
    for line in content.splitlines():
        if 'path=' in line and '.png' in line and 'ext_resource' in line:
            # find the anim name from the id e.g. id="t_idle_0"
            if 'id="t_' in line:
                id_start = line.find('id="t_') + 6
                id_end = line.find('"', id_start)
                tid = line[id_start:id_end]
                anim_name = tid.rsplit('_', 1)[0]
                anim_counts[anim_name] = anim_counts.get(anim_name, 0) + 1

    print(enemy + ': ' + str(frame_count) + ' frames')
    for anim in ANIMS:
        cnt = anim_counts.get(anim, 0)
        status = 'OK' if cnt > 0 else 'MISSING'
        print('  ' + anim + ': ' + str(cnt) + ' frames [' + status + ']')

    # Verify all PNGs exist
    missing_pngs = []
    for line in content.splitlines():
        if 'path="res://Assets' in line and '.png"' in line:
            start = line.find('path="res://') + 7
            end = line.find('"', start)
            res_path = line[start:end]
            local_path = res_path.replace('res://', '')
            if not os.path.exists(local_path):
                missing_pngs.append(local_path)

    if missing_pngs:
        print('  MISSING PNGs: ' + str(len(missing_pngs)))
        for m in missing_pngs[:3]:
            print('    ' + m)
        all_ok = False
    else:
        print('  All PNGs: OK')

    print('')

if all_ok:
    print('ALL CHECKS PASSED!')
else:
    print('SOME ISSUES FOUND - check above')
