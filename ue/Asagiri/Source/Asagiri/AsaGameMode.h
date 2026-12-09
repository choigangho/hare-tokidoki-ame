#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "AsaGameMode.generated.h"

/** 이야기 게임 모드: 1인칭 세키네(AAsaCharacter) + 장 진행(AAsaDirector). */
UCLASS()
class AAsaGameMode : public AGameModeBase
{
	GENERATED_BODY()
public:
	AAsaGameMode();
	virtual void StartPlay() override;
};
