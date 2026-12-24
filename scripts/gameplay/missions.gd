class_name Missions
extends RefCounted
## Mission data. Points are Vector3(x, height, z); height only matters for sky rings.

const LIST := [
	{"name": "First Gear to Durgadbail", "kn": "ಮಾರುಕಟ್ಟೆಗೆ ಮೊದಲ ಗೇರ್", "kind": "drive", "vehicle": -1,
		"brief": "Vidyanagar to the market. Honk at the cow, not at the aunty.",
		"start": Vector2(-126, -190), "face": Vector2(1, 0), "pace": 7.2,
		"cps": [Vector3(-88, 0, -150), Vector3(-60, 0, -110), Vector3(-30, 0, -50), Vector3(-30, 0, 55), Vector3(-92, 0, 100)]},
	{"name": "Flyover Since 2031", "kn": "ಮುಗಿಯದ ಫ್ಲೈಓವರ್", "kind": "drive", "vehicle": -1,
		"brief": "Circle the unfinished flyover through dust, craters and diversions.",
		"start": Vector2(5, 0), "face": Vector2(1, 0), "pace": 7.4,
		"cps": [Vector3(110, 0, -14), Vector3(205, 0, -14), Vector3(270, 0, -16), Vector3(205, 0, 14), Vector3(110, 0, 14), Vector3(20, 0, 0)]},
	{"name": "Suspension Test", "kn": "ಗುಂಡಿ ತಪ್ಪಿಸಿ", "kind": "health", "vehicle": -1,
		"brief": "Your suspension has a health bar. Dodge potholes to reach the temple.",
		"start": Vector2(60, -22), "face": Vector2(0, -1), "pace": 6.4,
		"cps": [Vector3(60, 0, -85), Vector3(50, 0, -165), Vector3(-30, 0, -188), Vector3(-90, 0, -190), Vector3(-150, 0, -152)]},
	{"name": "Halli Express", "kn": "ಹಳ್ಳಿ ಎಕ್ಸ್‌ಪ್ರೆಸ್", "kind": "drive", "vehicle": -1,
		"brief": "Farm tracks, red mud and coconut palms. Loop the village before the chai cools.",
		"start": Vector2(-150, 38), "face": Vector2(0, 1), "pace": 8.0,
		"cps": [Vector3(-195, 0, 108), Vector3(-256, 0, 160), Vector3(-285, 0, 222), Vector3(-350, 0, 180), Vector3(-352, 0, 80), Vector3(-235, 0, 0)]},
	{"name": "Namma Skyway", "kn": "ನಮ್ಮ ಸ್ಕೈವೇ", "kind": "fly", "vehicle": 1,
		"brief": "Press F, thread the sky rings, then land on the Skyport.",
		"start": Vector2(24, -22), "face": Vector2(0, 1), "pace": 9.0,
		"cps": [Vector3(20, 13, 14), Vector3(85, 17, 4), Vector3(160, 17, 0), Vector3(215, 19, -2), Vector3(262, 24, 38), Vector3(180, 27, 95), Vector3(60, 25, 100), Vector3(-30, 24, 60), Vector3(-30, 26, -40), Vector3(45, 34, -90), Vector3(118, 30, -78)]},
	{"name": "Free Roam", "kn": "ಸುತ್ತಾಟ", "kind": "free", "vehicle": -1,
		"brief": "No timer. Find all the hidden Dharwad pedhas, and try jumping the flyover gap.",
		"start": Vector2(-20, 0), "face": Vector2(1, 0), "pace": 0.0, "cps": []},
]
