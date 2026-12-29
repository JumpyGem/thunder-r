"""What gives each car its own character, following the real kind of car it is modelled on. Metres.
belt: how far up the side the fold runs, beltr: how sharp it is (small is a crease), sweep: how much it climbs towards the back. hollow: how far the doors curve in below it.
shoulder: radius of the top edge, lean: how far the side leans in to it, waist: narrower in the middle. wing: height of the wing tops over the front and rear wheels, wingl: half their length, wingx: where they sit.
valley: how high the bonnet meets the wing, ridge/ridgex/ridger: the folds in the bonnet. taper/taperl: how much the corners curve in at the front and back, and over what length.
nose, tail: the face seen from the side, as (how far up, how far back from the furthest point)."""
MODERN = [(0, .07), (.12, 0), (.35, .01), (.6, .03), (.85, .09), (1, .15)]; STERN = [(0, .15), (.3, .05), (.55, 0), (.8, .01), (1, .05)]
SHAPE = {
    # angular mid-engined Italian: a single wedge made of flat planes
    "Corsa Nera S": {"belt": .55, "beltr": .006, "sweep": .16, "hollow": .060, "shoulder": .010, "lean": .055, "waist": .040, "wing": (.050, .055), "wingl": (.75, .85), "valley": .05, "ridge": .022, "ridgex": .50, "ridger": .008, "taper": (.24, .06), "taperl": (.85, .4), "sill": .035,
        "nose": [(0, .02), (.15, 0), (.4, .07), (.7, .17), (1, .30)], "tail": [(0, .26), (.35, .12), (.6, .02), (.8, 0), (1, .03)]},
    # curvy mid-engined Italian
    "Vantiro GT": {"belt": .60, "beltr": .07, "sweep": .10, "hollow": .045, "shoulder": .09, "lean": .06, "waist": .035, "wing": (.085, .080), "wingl": (.75, .80), "valley": 0, "ridge": .006, "ridger": .06, "taper": (.26, .12), "taperl": (.85, .6), "nose": [(0, .03), (.15, 0), (.4, .04), (.7, .14), (1, .28)], "tail": [(0, .20), (.35, .08), (.65, 0), (.85, .02), (1, .07)]},
    # sixties American sports car: a knife edge all the way round and four peaked wings
    "Manta 427": {"belt": .66, "beltr": .006, "hollow": .040, "shoulder": .035, "lean": .075, "waist": .055, "wing": (.070, .066), "wingl": (.85, .80), "wingx": .55, "valley": 0, "ridge": .020, "ridgex": .36, "ridger": .015, "taper": (.20, .22), "taperl": (.9, .9),
        "nose": [(0, .22), (.3, .13), (.62, 0), (.7, .02), (.85, .10), (1, .24)], "tail": [(0, .20), (.35, .08), (.66, 0), (.8, .03), (1, .14)]},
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
    "Cielo Spyder": {"belt": .60, "beltr": .035, "sweep": .06, "hollow": .034, "shoulder": .06, "lean": .055, "waist": .030, "wing": (.060, .055), "wingl": (.75, .75), "valley": 0, "ridge": .012, "ridger": .03, "taper": (.24, .20), "taperl": (.75, .7), "nose": [(0, .05), (.2, 0), (.5, .03), (.75, .11), (1, .24)], "tail": [(0, .14), (.35, .02), (.6, 0), (.85, .06), (1, .13)]},
    # Californian electric saloon
    "Volta": {"belt": .72, "beltr": .020, "sweep": .05, "hollow": .036, "shoulder": .05, "lean": .055, "waist": .018, "wing": (.045, .032), "wingl": (.75, .75), "valley": 0, "ridge": .010, "ridger": .03, "taper": (.20, .13), "taperl": (.75, .6), "nose": [(0, .07), (.15, 0), (.4, .01), (.7, .06), (1, .20)], "tail": [(0, .18), (.35, .05), (.6, .02), (.88, 0), (1, .02)]},
    # British limousine: tall, upright, a spine down the bonnet
    "Regent": {"belt": .84, "beltr": .010, "hollow": .014, "shoulder": .018, "lean": .025, "wing": (.022, .006), "valley": .15, "ridge": .010, "ridgex": .34, "ridger": .015, "taper": (.05, .14), "taperl": (.35, .8), "nose": [(0, .05), (.15, 0), (.4, .02), (.9, .02), (1, .05)], "tail": [(0, .20), (.3, .05), (.5, 0), (.8, .06), (1, .14)]},
    # working pickup
    "Drover": {"belt": .72, "beltr": .012, "hollow": .026, "shoulder": .018, "lean": .022, "waist": .012, "wing": (.022, .012), "valley": .3, "ridge": .028, "ridgex": .62, "ridger": .015, "taper": (.09, .02), "taperl": (.4, .2), "nose": [(0, .08), (.15, 0), (.4, 0), (.46, .05), (.9, .05), (1, .10)], "tail": [(0, .06), (.2, 0), (1, 0)]},
    # French hypercar: huge haunches either side of a narrow teardrop
    "Zenith": {"belt": .52, "beltr": .010, "sweep": .20, "hollow": .095, "shoulder": .05, "lean": .06, "waist": .065, "wing": (.105, .090), "wingl": (.75, .95), "valley": -.3, "ridge": .012, "ridger": .02, "taper": (.28, .10), "taperl": (.85, .5), "nose": [(0, .02), (.15, 0), (.4, .06), (.7, .18), (1, .32)], "tail": [(0, .28), (.35, .14), (.6, .04), (.85, 0), (1, .04)]},
}
SHAPE["Toro Furia"] = {"like": "Corsa Nera S", "hollow": .070, "wing": (.060, .060)}
