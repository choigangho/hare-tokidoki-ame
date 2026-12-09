#include "AsaGameMode.h"
#include "AsaCharacter.h"
#include "AsaDirector.h"
#include "GameFramework/PlayerController.h"
#include "Engine/World.h"

AAsaGameMode::AAsaGameMode()
{
	DefaultPawnClass = AAsaCharacter::StaticClass();
	PlayerControllerClass = APlayerController::StaticClass();
}

void AAsaGameMode::StartPlay()
{
	Super::StartPlay();
	FActorSpawnParameters P;
	P.Name = TEXT("AsaDirector");
	GetWorld()->SpawnActor<AAsaDirector>(AAsaDirector::StaticClass(), FTransform::Identity, P);
}
