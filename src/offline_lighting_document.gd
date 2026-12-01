extends RefCounted
# Optional settings travel with the existing per-sequence lighting document.
static func settings(video: Dictionary) -> Dictionary:
	return video.get("scene_lighting",{}).get("offline",{"enabled":false,"samples":64,"bounces":6,"exposure":0.})

static func error(value: Variant) -> String:
	if not value is Dictionary or not value.get("enabled") is bool:return "Invalid offline lighting settings."
	if value.get("backend","cycles") not in ["cycles","godot"]:return "Choose Cycles CPU or Godot native path tracing."
	for field in ["samples","bounces"]:
		var n=value.get(field)
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floor(float(n)):return "Offline samples and bounces must be whole numbers."
	if value.samples<1 or value.samples>4096 or value.bounces<0 or value.bounces>32:return "Choose 1–4096 samples and 0–32 light bounces."
	var exposure=value.get("exposure")
	if not (exposure is int or exposure is float) or not is_finite(float(exposure)) or absf(float(exposure))>16:return "Offline exposure must be −16 to +16 stops."
	return ""
