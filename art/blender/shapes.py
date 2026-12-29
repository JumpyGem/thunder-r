"""What gives each car its own character, following the real kind of car it is modelled on. Metres.
belt: how far up the side the fold runs, beltr: how sharp it is (small is a crease), sweep: how much it climbs towards the back. hollow: how far the doors curve in below it.
shoulder: radius of the top edge, lean: how far the side leans in to it, waist: narrower in the middle. wing: height of the wing tops over the front and rear wheels, wingl: half their length, wingx: where they sit.
valley: how high the bonnet meets the wing, ridge/ridgex/ridger: the folds in the bonnet. taper/taperl: how much the corners curve in at the front and back, and over what length.
nose, tail: the face seen from the side, as (how far up, how far back from the furthest point)."""
MODERN = [(0, .07), (.12, 0), (.35, .01), (.6, .03), (.85, .09), (1, .15)]; STERN = [(0, .15), (.3, .05), (.55, 0), (.8, .01), (1, .05)]
SHAPE = {
    # angular mid-engined Italian: a single wedge made of flat planes
    "Corsa Nera S": {"rise": {-2.38: (.49, .51), -2.22: (.575, .575), -1.85: (.695, .655)}, "belt": .58, "beltr": .008, "sweep": .12, "hollow": .034, "shoulder": .012, "lean": .040, "waist": .022, "wing": (.018, .026), "wingl": (.70, .85), "valley": .55, "ridge": .012, "ridgex": .50, "ridger": .010, "taper": (.10, .04), "taperl": (.60, .35), "sill": .035,
        "nose": [(0, .05), (.18, 0), (.42, .02), (.7, .07), (1, .16)], "tail": [(0, .16), (.35, .07), (.6, .01), (.8, 0), (1, .02)]},
    # curvy mid-engined Italian
    "Vantiro GT": {"rise": {-2.32: (.53, .55), -2.16: (.62, .625), -1.8: (.755, .71)}, "belt": .62, "beltr": .05, "sweep": .08, "hollow": .028, "shoulder": .06, "lean": .045, "waist": .020, "wing": (.034, .038), "wingl": (.75, .85), "valley": .35, "ridge": .006, "ridger": .06, "taper": (.13, .08), "taperl": (.65, .5), "nose": [(0, .06), (.18, 0), (.42, .015), (.7, .06), (1, .15)], "tail": [(0, .14), (.35, .05), (.65, 0), (.85, .01), (1, .04)]},
    # sixties American sports car: a knife edge all the way round and four peaked wings
    "Manta 427": {"rise": {-2.30: (.55, .59), -2.14: (.65, .67), -1.82: (.80, .77)}, "belt": .66, "beltr": .008, "hollow": .028, "shoulder": .030, "lean": .055, "waist": .034, "wing": (.042, .046), "wingl": (.85, .85), "wingx": .55, "valley": .25, "ridge": .016, "ridgex": .36, "ridger": .015, "taper": (.12, .14), "taperl": (.7, .7),
        "nose": [(0, .16), (.3, .08), (.60, 0), (.7, .01), (.85, .05), (1, .13)], "tail": [(0, .15), (.35, .05), (.66, 0), (.8, .02), (1, .09)]},
    # 1970 muscle car: long, wide, hips over the back wheels and a nose that leans forward
    "Brawler 70": {"belt": .72, "beltr": .008, "sweep": .07, "hollow": .035, "shoulder": .016, "lean": .030, "waist": .022, "wing": (.010, .055), "wingl": (.8, .95), "valley": .5, "ridge": .022, "ridgex": .42, "ridger": .012, "taper": (.05, .05), "taperl": (.35, .35),
        "nose": [(0, .13), (.22, .01), (.44, .01), (.50, .06), (.88, .05), (.95, 0), (1, .01)], "tail": [(0, .16), (.3, .03), (.5, .02), (.56, .05), (.9, .04), (.96, 0), (1, .01)]},
    # Swedish estate: wide flat shoulders
    "Marlowe Estate": {"belt": .75, "beltr": .010, "sweep": .03, "hollow": .034, "shoulder": .014, "lean": .055, "wing": (.014, .014), "valley": .30, "ridge": .018, "ridgex": .60, "ridger": .012, "taper": (.16, .10), "taperl": (.65, .5), "nose": [(0, .06), (.12, 0), (.35, .01), (.75, .03), (.9, .07), (1, .15)], "tail": STERN},
    "Taxi": {"like": "Marlowe Estate"}, "Police car": {"like": "Marlowe Estate"},
    # German hatchback: one straight line pressed from lamp to lamp
    "Hopper": {"belt": .76, "beltr": .006, "sweep": .02, "hollow": .030, "shoulder": .016, "lean": .045, "wing": (.016, .012), "ridge": .014, "ridger": .012, "taper": (.16, .10), "taperl": (.55, .4), "nose": MODERN, "tail": STERN},
    "Hopper RS": {"like": "Hopper", "waist": .025},
    # little round Italian
    "Pip": {"belt": .70, "beltr": .025, "hollow": .022, "shoulder": .045, "lean": .055, "wing": (.022, .016), "ridge": .010, "ridgex": .7, "ridger": .03, "valley": .1, "taper": (.17, .15), "taperl": (.55, .5), "nose": [(0, .08), (.2, .01), (.45, 0), (.7, .03), (.88, .09), (1, .18)], "tail": [(0, .10), (.3, 0), (.6, .02), (.85, .08), (1, .15)]},
    # little Japanese open top
    "Cielo Spyder": {"rise": {-2.02: (.57, .60), -1.88: (.66, .69)}, "belt": .62, "beltr": .035, "sweep": .05, "hollow": .026, "shoulder": .045, "lean": .045, "waist": .018, "wing": (.030, .030), "wingl": (.75, .75), "valley": .3, "ridge": .010, "ridger": .03, "taper": (.14, .13), "taperl": (.6, .6), "nose": [(0, .06), (.2, 0), (.5, .02), (.75, .06), (1, .15)], "tail": [(0, .11), (.35, .02), (.6, 0), (.85, .04), (1, .09)]},
    # Californian electric saloon
    "Volta": {"belt": .72, "beltr": .020, "sweep": .05, "hollow": .036, "shoulder": .05, "lean": .055, "waist": .018, "wing": (.045, .032), "wingl": (.75, .75), "valley": 0, "ridge": .010, "ridger": .03, "taper": (.20, .13), "taperl": (.75, .6), "nose": [(0, .07), (.15, 0), (.4, .01), (.7, .06), (1, .20)], "tail": [(0, .18), (.35, .05), (.6, .02), (.88, 0), (1, .02)]},
    # British limousine: tall, upright, a spine down the bonnet
    "Regent": {"belt": .84, "beltr": .010, "hollow": .014, "shoulder": .018, "lean": .025, "wing": (.022, .006), "valley": .15, "ridge": .010, "ridgex": .34, "ridger": .015, "taper": (.05, .14), "taperl": (.35, .8), "nose": [(0, .05), (.15, 0), (.4, .02), (.9, .02), (1, .05)], "tail": [(0, .20), (.3, .05), (.5, 0), (.8, .06), (1, .14)]},
    # working pickup
    "Drover": {"belt": .72, "beltr": .012, "hollow": .026, "shoulder": .018, "lean": .022, "waist": .012, "wing": (.022, .012), "valley": .3, "ridge": .028, "ridgex": .62, "ridger": .015, "taper": (.09, .02), "taperl": (.4, .2), "nose": [(0, .08), (.15, 0), (.4, 0), (.46, .05), (.9, .05), (1, .10)], "tail": [(0, .06), (.2, 0), (1, 0)]},
    # French hypercar: huge haunches either side of a narrow teardrop
    "Zenith": {"rise": {-2.28: (.47, .49), -2.1: (.57, .57), -1.7: (.73, .65)}, "belt": .56, "beltr": .012, "sweep": .14, "hollow": .050, "shoulder": .035, "lean": .045, "waist": .034, "wing": (.034, .045), "wingl": (.75, .95), "valley": .25, "ridge": .010, "ridger": .02, "taper": (.13, .07), "taperl": (.65, .45), "nose": [(0, .05), (.18, 0), (.42, .02), (.7, .07), (1, .16)], "tail": [(0, .18), (.35, .09), (.6, .03), (.85, 0), (1, .03)]},
}
SHAPE["Toro Furia"] = {"like": "Corsa Nera S", "hollow": .040, "wing": (.022, .034)}
