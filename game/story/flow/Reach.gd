class_name HareStoryReach extends RefCounted
## 여러 가지를 만질 수 있을 때 지금 겨눈 것 하나를 고른다. 벽이나 문 너머에 있는 것은 고르지 않는다.
##     var one := HareStoryReach.pick(body,rows)
## rows 의 한 줄: {"at": 자리, "far": 닿는 거리(1.6), "wide": 겨눔이 빗나가도 되는 각도(35도), "first": 겹칠 때 앞세우는 정도(0~1), "slack": 자리가 물건 속에 묻힌 깊이(.35)}
## 아무것도 겨누지 않으면 빈 것을 준다.

static func pick(body: HareBody,rows: Array) -> Dictionary:
	var eye := body.now.origin
	var way := -body.now.basis.z
	var best := {}
	var least := INF
	for row: Dictionary in rows:
		var by: Vector3 = row.at-eye
		var far := by.length()
		if far>float(row.get("far",1.6))+.55:
			continue
		var off := rad_to_deg(way.angle_to(by)) if far>.05 else 0.
		# 가까울수록 같은 물건도 크게 보이니 더 너그럽게 본다.
		var wide := float(row.get("wide",35.))+clampf((1.-far)*30.,0.,25.)
		if off>wide:
			continue
		var worth := off+far*4.-float(row.get("first",0.))*30.
		if worth<least and seen(body,row.at,float(row.get("slack",.35))):
			least = worth
			best = row
	return best

## 눈에서 그 자리까지 막힌 것이 없는가
static func seen(body: HareBody,at: Vector3,slack := .35) -> bool:
	var hit := body.ray(body.now.origin,at)
	return hit.is_empty() or (hit.position as Vector3).distance_to(at)<slack
