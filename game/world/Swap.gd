class_name HareSwap
## 셰이더 글의 한 부분을 찾아 바꾼다. String.replace 는 못 찾아도 말없이 지나가 그림이 통째로 빠진 채 켜진 적이 있다
## (2026-12-25, 윈도우 git 이 줄 끝을 CRLF 로 바꿔 받음). 못 찾으면 오류를 남긴다.
##   shader.code = HareSwap.text(source.code,["찾을 글","바꿀 글", ...])
static func text(code: String,pairs: Array) -> String:
	code = code.replace("\r\n","\n")
	for i in range(0,pairs.size(),2):
		if not code.contains(pairs[i]):
			push_error("[shader] 바꿀 글을 찾지 못함: "+str(pairs[i]).strip_edges().left(60))
		code = code.replace(pairs[i],pairs[i+1])
	return code
