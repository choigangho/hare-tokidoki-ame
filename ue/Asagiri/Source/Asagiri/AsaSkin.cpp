#include "AsaSkin.h"
#include "AsaActing.h"
#include "AsaFigure.h"
#include "AsaLog.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"

UAsaSkin::UAsaSkin()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickGroup = TG_PrePhysics;
}

void UAsaSkin::TryApply()
{
	bTried = true;
	AAsaFigure* F = Cast<AAsaFigure>(GetOwner());
	if (!F || !F->Body || F->Tags.Num() == 0) { bTried = F && F->Tags.Num() > 0; return; }   // 이름표가 붙을 때까지 다시
	const FString Id = F->Tags[0].ToString();
	USkeletalMesh* SK = LoadObject<USkeletalMesh>(nullptr, *FString::Printf(TEXT("/Game/Chars/%s/SK_%s.SK_%s"), *Id, *Id, *Id));
	if (!SK) return;                                                            // 에셋 없음 → 도형 그대로
	Mesh = NewObject<USkeletalMeshComponent>(F, TEXT("Skin"));
	Mesh->SetupAttachment(F->GetRootComponent());                               // Body 말고 Root: 도형 흔들기가 겹치지 않게
	Mesh->SetSkeletalMesh(SK);
	Mesh->SetRelativeRotation(FRotator(0, MeshYaw, 0));
	Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Mesh->SetCastShadow(true);
	Mesh->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::OnlyTickPoseWhenRendered;   // 안 보일 땐 애니 계산 쉼(8 GB 맥)
	if (UClass* ABP = LoadObject<UClass>(nullptr, TEXT("/Game/Chars/ABP_Figure.ABP_Figure_C"))) Mesh->SetAnimInstanceClass(ABP);
	Mesh->RegisterComponent();
	// 도형 몸 숨기기: 우산 밑 부품만 남김. 가슴 카메라(Body 에 바로 붙은 Cube)는 가슴 뼈로.
	for (UStaticMeshComponent* P : F->Parts)
	{
		if (!P) continue;
		if (P->IsAttachedTo(F->UmbrellaRoot)) continue;
		if (P->GetAttachParent() == F->Body && P->GetStaticMesh() && P->GetStaticMesh()->GetName() == TEXT("Cube") && Mesh->DoesSocketExist(ChestBone))
		{
			P->AttachToComponent(Mesh, FAttachmentTransformRules::KeepWorldTransform, ChestBone);
			continue;
		}
		P->SetHiddenInGame(true);
	}
	UE_LOG(LogAsa, Display, TEXT("[asa] %s 진짜 몸 입힘(%s)"), *Id, *SK->GetName());
}

void UAsaSkin::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(Dt, TickType, ThisTickFunction);
	if (!bTried) TryApply();
	if (!Mesh) return;
	// 액터가 숨으면(감독 Hidden) 메시도 따라 숨음. 우산 켬/끔은 AsaFigure 가 그대로 함.
}

void UAsaFigureAnim::NativeUpdateAnimation(float Dt)
{
	Super::NativeUpdateAnimation(Dt);
	AAsaFigure* F = Cast<AAsaFigure>(GetOwningActor());
	if (!F) return;
	Speed = F->CurSpeed;
	bUmbrella = F->bUmbrella;
	if (UAsaActing* A = F->FindComponentByClass<UAsaActing>())
	{
		Act = A->Current();
		bActing = Act != NAME_None;
		bCompanion = A->GetCompanion().bOn;
	}
	else { Act = NAME_None; bActing = false; bCompanion = false; }
}
