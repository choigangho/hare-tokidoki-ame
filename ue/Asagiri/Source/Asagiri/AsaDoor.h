#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AsaDoor.generated.h"

class UStaticMeshComponent;

/**
 * 여닫는 문(경첩). 霧屋 뒷문·앞문, 방공호 철문, 지학실 준비실 문 등.
 * - 기존 문 메시를 쓰려면 그 액터에 태그(DoorTag)를 달고 이 액터를 경첩 자리에 둠 → 시작할 때 붙여서 같이 돎.
 * - 태그가 없으면 자리표시 판(폭·높이·두께)을 스스로 만듦.
 * - 시오리 등 인물(AAsaFigure)이 가까이 오면 저절로 열리고, 플레이어는 E(잠기지 않았을 때).
 * - 감독에서: {"t":"door","tag":"kiri_back","open":true} / {"locked":true}
 */
UCLASS()
class AAsaDoor : public AActor
{
	GENERATED_BODY()
public:
	AAsaDoor();
	virtual void BeginPlay() override;
	virtual void Tick(float Dt) override;

	UPROPERTY(EditAnywhere, Category = "Asa") FName DoorTag;              // 같이 돌릴 기존 메시 액터의 태그
	UPROPERTY(EditAnywhere, Category = "Asa") float Width = 85.f;
	UPROPERTY(EditAnywhere, Category = "Asa") float Height = 190.f;
	UPROPERTY(EditAnywhere, Category = "Asa") float Thick = 4.f;
	UPROPERTY(EditAnywhere, Category = "Asa") float OpenYaw = 95.f;       // 여는 쪽(- 면 반대)
	UPROPERTY(EditAnywhere, Category = "Asa") float Speed = 1.6f;         // 1초에 몇 번 열 수 있는 빠르기
	UPROPERTY(EditAnywhere, Category = "Asa") bool bLocked = false;
	UPROPERTY(EditAnywhere, Category = "Asa") bool bAutoForFigures = true;
	UPROPERTY(EditAnywhere, Category = "Asa") bool bSticky = false;        // 녹슨 문: 처음 열 때 한 번 덜컥 멈춤
	UPROPERTY(EditAnywhere, Category = "Asa") FLinearColor Color = FLinearColor(0.32f, 0.3f, 0.27f);

	void SetOpen(bool b) { bWantOpen = b; HoldT = b ? 1e9f : 0.f; }
	void SetLocked(bool b) { bLocked = b; if (b) bWantOpen = false; }
	bool IsOpen() const { return Open > 0.9f; }
	/** 문 소리 등 연출 훅(나중에 소리 붙일 때): 열리기 시작 / 닫힘 */
	DECLARE_MULTICAST_DELEGATE_TwoParams(FOnDoor, AAsaDoor*, bool /*bOpening*/);
	FOnDoor OnDoor;

	UPROPERTY(VisibleAnywhere) USceneComponent* Root;
	UPROPERTY(VisibleAnywhere) USceneComponent* Hinge;
	UPROPERTY(VisibleAnywhere) UStaticMeshComponent* Panel;

private:
	bool bWantOpen = false; float Open = 0.f; float HoldT = 0.f; bool bJammed = false; float JamT = 0.f;
	FVector Center() const;
};
