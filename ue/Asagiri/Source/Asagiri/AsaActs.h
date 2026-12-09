#pragma once
#include "CoreMinimal.h"
#include "Dom/JsonObject.h"

class UWorld;
class AAsaFigure;
class UAsaActing;
class UAsaHands;
class UAsaBody;
class UAsaPace;

/**
 * 감독(AAsaDirector)과 동작 부품을 잇는 얇은 층. 감독 파일은 거의 안 건드리게:
 *   1) Director::Fig() 에서 만든 인형에 F->Tags.Add(FName(*Id));
 *   2) UpdateStep 맨 끝 '모르는 단계' 앞에서
 *        bool bDone = false; if (AsaActs::HandleStep(GetWorld(), Step, StepT, Dt, bDone)) return bDone;
 *   3) StartChapter 에서 AsaActs::OnChapter(GetWorld(), Era);
 * (docs/design/v10/motion/director_hook.patch 가 이 세 군데)
 *
 * 새 단계(story.json):
 *   {"t":"act","id":"shiori","anim":"sit_window","wait":false}         인물 동작(이름 = 장면표 shiori.anim)
 *   {"t":"act","id":"shiori","stop":true}                               동작 풀기
 *   {"t":"companion","id":"shiori","on":true,"side":"right","dist":45,"face_player":false}   옆에 붙어 걷기
 *   {"t":"hands","pose":"umbrella","sec":0,"sleeve":"coat"}             1인칭 손
 *   {"t":"hands","act":"key_turn","wait":true}                          한 번 하는 손동작(자세는 그대로)
 *   {"t":"body","do":"sit","at":[x,y,z],"face":[x,y,z],"eye":78}        앉기(stand·slip·nod·cap·stop_near·free·posture)
 *   {"t":"door","tag":"kiri_back","open":true,"locked":false}           문
 *   {"t":"body","do":"pace_echo","hold":4,"fade":3}                    2036 같은 길 걸음 묶음을 지금 바로(보통은 자리로 저절로)
 */
namespace AsaActs
{
	bool HandleStep(UWorld* W, const TSharedPtr<FJsonObject>& Step, float StepT, float Dt, bool& bDone);
	void OnChapter(UWorld* W, int32 Era);
	/** 카메라 부품(UI 스레드 AsaFilm)이 매 프레임 부름. A = 눈에 댄 정도 0~1.
	 *  몸: 걸음 느려짐(최고 110)·뛰기 없음·흔들림 반. 손: 내 손은 비킴, 2036 우산은 어깨에. */
	void OnCameraRaise(UWorld* W, float A);

	AAsaFigure* FindFigure(UWorld* W, const FString& Id);
	UAsaActing* Acting(AAsaFigure* F);
	UAsaHands* Hands(UWorld* W);
	UAsaBody* Body(UWorld* W);
	UAsaPace* Pace(UWorld* W);
}
