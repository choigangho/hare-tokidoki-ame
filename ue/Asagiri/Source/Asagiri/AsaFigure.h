#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AsaFigure.generated.h"

class UStaticMeshComponent;
class UMaterialInstanceDynamic;

/** 사람 자리표시(시오리·소마·다카노): 기본 도형으로 만든 몸 + 걸음 흔들기. 뒷모습·우산 실루엣이 읽히는 정도. */
UCLASS()
class AAsaFigure : public AActor
{
	GENERATED_BODY()
public:
	AAsaFigure();
	virtual void Tick(float Dt) override;

	/** h = 키(cm), 색: 치마/바지, 윗옷, 조끼, 머리카락 */
	void Build(float H, FLinearColor Skirt, FLinearColor Top, FLinearColor Vest, FLinearColor Hair, bool bPonytail);
	void SetUmbrella(bool b);
	/** 발 위치로 옮김(땅에 붙임). Speed = 이번 프레임 이동 속도(걸음 흔들기용) */
	void PlaceAt(const FVector& Feet, float Speed, float Dt);
	void FaceTo(const FVector& P, float Dt, float Rate = 5.f);
	void FaceDir(const FVector& D, float Dt, float Rate = 6.f);

	UPROPERTY() USceneComponent* Root;
	UPROPERTY() USceneComponent* Body;
	UPROPERTY() TArray<UStaticMeshComponent*> Parts;
	UPROPERTY() UStaticMeshComponent* LegL;
	UPROPERTY() UStaticMeshComponent* LegR;
	UPROPERTY() UStaticMeshComponent* ArmL;
	UPROPERTY() UStaticMeshComponent* ArmR;
	UPROPERTY() UStaticMeshComponent* Head;
	UPROPERTY() USceneComponent* UmbrellaRoot;

	float Phase = 0.f, Scale = 1.f, CurSpeed = 0.f;
	bool bUmbrella = false;

private:
	UStaticMeshComponent* Part(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot = FRotator::ZeroRotator);
};
