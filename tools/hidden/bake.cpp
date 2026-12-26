// 정점마다 하늘빛, 되비친 햇빛, 등불을 미리 잰다. 햇빛 자체는 화면에서 그린다.
#include <cstdio>
#include <cmath>
#include <vector>
#include <thread>
#include <atomic>
#include <algorithm>
#include <cstdint>
#include <random>
using namespace std;
struct V{float x,y,z;};
static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};}static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};}static V operator*(V a,float s){return{a.x*s,a.y*s,a.z*s};}
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}static V norm(V a){return a*(1/sqrtf(dot(a,a)+1e-20f));}
struct N{float lo[3],hi[3];int l,c;};
int nv,nt,nl;vector<V>P,Nr,A;vector<int>T;vector<uint8_t>leaf;struct L{V p;float i;};vector<L>lamps;vector<N>nodes;vector<int>ord;vector<V>e0,e1,e2;
void build(int id,int b,int e,vector<V>&c){
  float lo[3]={1e9,1e9,1e9},hi[3]={-1e9,-1e9,-1e9},cl[3]={1e9,1e9,1e9},ch[3]={-1e9,-1e9,-1e9};
  for(int i=b;i<e;i++){for(int k=0;k<3;k++){float*v=&P[T[ord[i]*3+k]].x;for(int a=0;a<3;a++){lo[a]=min(lo[a],v[a]);hi[a]=max(hi[a],v[a]);}}float*q=&c[ord[i]].x;for(int a=0;a<3;a++){cl[a]=min(cl[a],q[a]);ch[a]=max(ch[a],q[a]);}}
  for(int a=0;a<3;a++){nodes[id].lo[a]=lo[a]-1e-4f;nodes[id].hi[a]=hi[a]+1e-4f;}
  if(e-b<=4){nodes[id].l=b;nodes[id].c=e-b;return;}
  int ax=0;for(int a=1;a<3;a++)if(ch[a]-cl[a]>ch[ax]-cl[ax])ax=a;
  // SAH 묶음
  const int B=12;int best=-1;float bc=1e30f,w=ch[ax]-cl[ax];int m;
  if(w>1e-6f){int cnt[B]={};float bl[B][3],bh[B][3];for(int i=0;i<B;i++)for(int a=0;a<3;a++){bl[i][a]=1e9;bh[i][a]=-1e9;}
    auto bin=[&](int t){int k=(int)((&c[t].x)[ax]*B/w-cl[ax]*B/w);return max(0,min(B-1,k));};
    for(int i=b;i<e;i++){int k=bin(ord[i]);cnt[k]++;for(int j=0;j<3;j++){float*v=&P[T[ord[i]*3+j]].x;for(int a=0;a<3;a++){bl[k][a]=min(bl[k][a],v[a]);bh[k][a]=max(bh[k][a],v[a]);}}}
    auto ar=[](float*l,float*h){float x=h[0]-l[0],y=h[1]-l[1],z=h[2]-l[2];return x<0?0.f:x*y+y*z+z*x;};
    for(int s=1;s<B;s++){float l1[3]={1e9,1e9,1e9},h1[3]={-1e9,-1e9,-1e9},l2[3]={1e9,1e9,1e9},h2[3]={-1e9,-1e9,-1e9};int n1=0,n2=0;for(int i=0;i<B;i++){float*l=i<s?l1:l2,*h=i<s?h1:h2;(i<s?n1:n2)+=cnt[i];for(int a=0;a<3;a++){l[a]=min(l[a],bl[i][a]);h[a]=max(h[a],bh[i][a]);}}if(!n1||!n2)continue;float q=ar(l1,h1)*n1+ar(l2,h2)*n2;if(q<bc){bc=q;best=s;}}
    if(best>0)m=partition(ord.begin()+b,ord.begin()+e,[&](int t){return bin(t)<best;})-ord.begin();}
  if(best<0){m=(b+e)/2;}
  int l=nodes.size();nodes.resize(l+2);nodes[id].l=l;nodes[id].c=0;build(l,b,m,c);build(l+1,m,e,c);}
// 가장 가까운 삼각형. any 면 막히는지만 본다.
int hit(V o,V d,float&tm,bool any){V iv{1/d.x,1/d.y,1/d.z};int st[64],n=0;st[n++]=0;int r=-1;
  while(n){N&q=nodes[st[--n]];float t0=1e-4f,t1=tm;for(int a=0;a<3;a++){float oo=(&o.x)[a],ii=(&iv.x)[a],u=(q.lo[a]-oo)*ii,v=(q.hi[a]-oo)*ii;if(u>v)swap(u,v);t0=max(t0,u);t1=min(t1,v);}if(t0>t1)continue;
    if(q.c){for(int i=q.l;i<q.l+q.c;i++){int t=ord[i];V p=cross(d,e2[t]);float dt=dot(e1[t],p);if(fabsf(dt)<1e-12f)continue;float f=1/dt;V s=o-e0[t];float u=dot(s,p)*f;if(u<0||u>1)continue;V w=cross(s,e1[t]);float v=dot(d,w)*f;if(v<0||u+v>1)continue;float k=dot(e2[t],w)*f;if(k>1e-3f&&k<tm){tm=k;r=t;if(any)return r;}}}
    else{int a=q.l,b=q.l+1;st[n++]=a;st[n++]=b;}}
  return r;}
V sun=norm({-.50f,-.60f,.66f});const V SUNC={2.7f,2.42f,1.95f},SKY={.62f,.80f,1.08f},HOR={.95f,.95f,.92f},LC={1.f,.66f,.34f};
V direct(V p,V n,bool lf){V o{0,0,0};float c=dot(sun,n);if(lf)c=fabsf(c)*.6f+.15f;if(c>0){float t=1e6;if(hit(p+n*.012f,sun,t,true)<0)o=SUNC*c;}
  for(auto&l:lamps){V d=l.p-p;float r2=dot(d,d);if(r2>144)continue;float r=sqrtf(r2);d=d*(1/r);float k=dot(d,n);if(lf)k=fabsf(k);if(k<=0)continue;float t=r-.14f;if(hit(p+n*.012f,d,t,true)<0)o=o+LC*(l.i*k/(r2+.12f)*(1-r/12));}return o;}
int main(int c,char**v){FILE*f=fopen(v[1],"rb");int R=atoi(v[3]);fread(&nv,4,1,f);fread(&nt,4,1,f);fread(&nl,4,1,f);P.resize(nv);Nr.resize(nv);A.resize(nv);leaf.resize(nv);T.resize(nt*3);lamps.resize(nl);
  fread(P.data(),12,nv,f);fread(Nr.data(),12,nv,f);fread(A.data(),12,nv,f);fread(leaf.data(),1,nv,f);fread(T.data(),12,nt,f);fread(lamps.data(),16,nl,f);fclose(f);
  ord.resize(nt);vector<V>ct(nt);e0.resize(nt);e1.resize(nt);e2.resize(nt);for(int i=0;i<nt;i++){ord[i]=i;V a=P[T[i*3]],b=P[T[i*3+1]],d=P[T[i*3+2]];ct[i]=(a+b+d)*(1/3.f);e0[i]=a;e1[i]=b-a;e2[i]=d-a;}
  nodes.reserve(nt*2);nodes.resize(1);build(0,0,nt,ct);
  // 모서리 점은 벽 속에 박혀 까맣게 나오기 쉬워, 재는 자리를 면 안쪽으로 조금 옮긴다
  {vector<V>sh(nv,V{0,0,0});vector<float>cn(nv,0);for(int i=0;i<nt;i++)for(int k=0;k<3;k++){int a=T[i*3+k];sh[a]=sh[a]+(ct[i]-P[a]);cn[a]+=1;}for(int i=0;i<nv;i++)if(cn[i]>0&&!leaf[i]){V d=sh[i]*(1/cn[i]);float l=sqrtf(dot(d,d));P[i]=P[i]+d*(l>1e-6f?min(.45f,.08f/l):0.f);}}
  vector<V>out(nv);atomic<int>nx{0};vector<thread>th;int W=thread::hardware_concurrency();
  for(int w=0;w<W;w++)th.emplace_back([&,w]{mt19937 g(w*7+1);uniform_real_distribution<float>U(0,1);
    for(;;){int b=nx.fetch_add(512);if(b>=nv)break;for(int i=b;i<min(nv,b+512);i++){V n=norm(Nr[i]),s{0,0,0};bool lf=leaf[i];
      for(auto&l:lamps){V d=l.p-P[i];float r2=dot(d,d);if(r2>144)continue;float r=sqrtf(r2);d=d*(1/r);float k=dot(d,n);if(lf)k=fabsf(k);if(k<=0)continue;float t=r-.14f;if(hit(P[i]+n*.02f,d,t,true)<0)s=s+LC*(l.i*k/(r2+.12f)*(1-r/12)*R);}
      float j0=U(g),j1=U(g);
      for(int k=0;k<R;k++){float a=fmodf(k*.61803399f+j0,1.f)*6.2831853f,q=(k+j1)/R;V th_{1,1,1};V o=P[i]+n*.02f,nn=n;
        for(int bn=0;bn<4;bn++){if(bn){a=U(g)*6.2831853f;q=U(g);}float r=sqrtf(q),z=sqrtf(1-q);V t=fabsf(nn.z)<.9f?norm(cross(nn,{0,0,1})):norm(cross(nn,{1,0,0})),bt=cross(nn,t);V d=t*(r*cosf(a))+bt*(r*sinf(a))+nn*z;float tm=1e6;int h=hit(o,d,tm,false);
          if(h<0){float e=max(0.f,d.z);V sk=d.z<-.02f?V{.35f,.38f,.38f}:HOR*(1-sqrtf(e))+SKY*sqrtf(e);s=s+V{th_.x*sk.x,th_.y*sk.y,th_.z*sk.z};break;}
          V gn=norm(cross(e1[h],e2[h]));bool hl=leaf[T[h*3]];if(dot(gn,d)>0)gn=gn*-1;V p=o+d*tm;V al=A[T[h*3]];th_={th_.x*al.x,th_.y*al.y,th_.z*al.z};V L_=direct(p,gn,hl);s=s+V{th_.x*L_.x,th_.y*L_.y,th_.z*L_.z};o=p+gn*.01f;nn=gn;}}
      out[i]=s*(1.f/R);}}});
  for(auto&t:th)t.join();f=fopen(v[2],"wb");fwrite(out.data(),12,nv,f);fclose(f);}
