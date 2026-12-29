import sys,time,bpy
sys.path.insert(0,'/root/work/props_src')
import ranch,house,nature,crops,village,race,animals,beasts,decor,lake,homes
F={}
for md in(ranch,house,nature,crops,village,race,animals,beasts,decor,lake,homes):
    for k,v in vars(md).items():
        if callable(v) and getattr(v,'__module__','')==md.__name__: F[k]=v
F.update(fence_rail=lambda:ranch.fence('fence_rail',0),fence_post=lambda:ranch.fence('fence_post',1),fence_broken=lambda:ranch.fence('fence_broken',2))
B1='barn house fence_rail fence_post fence_broken hay_round hay_stack hay_bale hay_loose wagon trough bucket well board_sign signpost lantern_post doghouse scarecrow flower_bed mailbox barrel crate bench'.split()
B2='tree_a tree_b tree_c tree_autumn birch pine apple_tree bush bush_flowers stump log rock_a rock_b rock_c boulder cobble cliff_a cliff_b cliff_c reeds flowers_a flowers_b tall_grass wheat_patch'.split()
B3='soil soil_wet weed carrot_1 carrot_2 carrot_3 millet_1 millet_2 millet_3 pumpkin_1 pumpkin_2 pumpkin_3 sunflower_1 sunflower_2 sunflower_3 hoe watering_can brush'.split()
B7='gate_arch plank_pile wheelbarrow laundry_line beehive'.split()
B4='bakery stable_yard cottage_a cottage_b cottage_c windmill stall bridge'.split()
B5='hurdle barrier flags race_arch grandstand cup barn2'.split()
B6='chicken duck crow butterfly sheep cow goat'.split()
B8='firewood old_wheel baskets hay_fork picnic milk_cans crowd_a crowd_b tent turn_sign finish_line'.split()
G={'b8':B8,'b5':B5,'b6':B6,'b4':B4,'b3':B3,'b7':B7,'b1':B1,'b2':B2}
for a in sys.argv[1:]:
    for n in G.get(a,[a]): F[n]()
