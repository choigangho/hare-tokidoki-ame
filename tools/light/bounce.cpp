// 상점가에서 튕긴 빛 굽기(bounce.py 가 번역해서 부른다). 모형(세모)과 설정을 읽어 칸마다 빛의 평균과 방향을 낸다.
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <thread>
#include <atomic>
#include <algorithm>
#include <cfloat>
#include <cstdint>
struct V{float x,y,z;V operator+(V o)const{return{x+o.x,y+o.y,z+o.z};}V operator-(V o)const{return{x-o.x,y-o.y,z-o.z};}V operator*(float s)const{return{x*s,y*s,z*s};}V operator*(V o)const{return{x*o.x,y*o.y,z*o.z};}float operator[](int i)const{return i==0?x:i==1?y:z;}};
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
static V unit(V a){return a*(1.f/std::sqrt(std::max(1e-20f,dot(a,a))));}
struct T{V a,e,f,n,c;int k;};
struct N{V lo,hi;int l,r,s,m;};
static std::vector<T> t;static std::vector<int> id;static std::vector<N> nodes;static std::vector<V> mid;
static int build(std::vector<N>&nodes,int s,int e,int deep){N q;q.lo={1e9,1e9,1e9};q.hi={-1e9,-1e9,-1e9};V cl=q.lo,ch=q.hi;
 for(int i=s;i<e;i++){T&x=t[id[i]];V p[3]={x.a,x.a+x.e,x.a+x.f};for(V v:p){q.lo={std::min(q.lo.x,v.x),std::min(q.lo.y,v.y),std::min(q.lo.z,v.z)};q.hi={std::max(q.hi.x,v.x),std::max(q.hi.y,v.y),std::max(q.hi.z,v.z)};}V m=mid[id[i]];cl={std::min(cl.x,m.x),std::min(cl.y,m.y),std::min(cl.z,m.z)};ch={std::max(ch.x,m.x),std::max(ch.y,m.y),std::max(ch.z,m.z)};}
 int me=nodes.size();q.s=s;q.m=e-s;q.l=q.r=-1;nodes.push_back(q);if(e-s<=4)return me;
 V d=ch-cl;int ax=d.x>d.y&&d.x>d.z?0:d.y>d.z?1:2;if(d[ax]<1e-6f)return me;
 // 넓이로 나눌 자리를 고른다
 const int B=16;int n[B]={};V lo[B],hi[B];for(int i=0;i<B;i++){lo[i]={1e9,1e9,1e9};hi[i]={-1e9,-1e9,-1e9};}
 auto bin=[&](int i){return std::min(B-1,int((mid[i][ax]-cl[ax])/d[ax]*B));};
 for(int i=s;i<e;i++){int b=bin(id[i]);n[b]++;T&x=t[id[i]];V p[3]={x.a,x.a+x.e,x.a+x.f};for(V v:p){lo[b]={std::min(lo[b].x,v.x),std::min(lo[b].y,v.y),std::min(lo[b].z,v.z)};hi[b]={std::max(hi[b].x,v.x),std::max(hi[b].y,v.y),std::max(hi[b].z,v.z)};}}
 float best=1e30;int cut=-1;for(int c=1;c<B;c++){float cost=0;int tot=0;for(int side=0;side<2;side++){V a={1e9,1e9,1e9},b={-1e9,-1e9,-1e9};int k=0;for(int i=side?c:0;i<(side?B:c);i++)if(n[i]){k+=n[i];a={std::min(a.x,lo[i].x),std::min(a.y,lo[i].y),std::min(a.z,lo[i].z)};b={std::max(b.x,hi[i].x),std::max(b.y,hi[i].y),std::max(b.z,hi[i].z)};}if(!k){cost=1e30;break;}V w=b-a;cost+=k*(w.x*w.y+w.y*w.z+w.z*w.x);tot+=k;}if(cost<best){best=cost;cut=c;}}
 if(cut<0)return me;auto it=std::partition(id.begin()+s,id.begin()+e,[&](int i){return bin(i)<cut;});int m=it-id.begin();if(m==s||m==e)return me;
 if(!deep){int l=build(nodes,s,m,0),r=build(nodes,m,e,0);nodes[me].l=l;nodes[me].r=r;return me;}
 // 위쪽 몇 갈래는 따로 지어 이어 붙인다
 std::vector<N> L,R;std::thread one([&]{build(L,s,m,deep-1);});build(R,m,e,deep-1);one.join();
 for(int side=0;side<2;side++){int at=nodes.size();(side?nodes[me].r:nodes[me].l)=at;for(N x:side?R:L){if(x.l>=0){x.l+=at;x.r+=at;}nodes.push_back(x);}}
 return me;}
struct R{uint32_t s;float f(){s^=s<<13;s^=s>>17;s^=s<<5;return (s>>8)*(1.f/16777216.f);}};
// 상자에 닿기까지의 거리. 닿지 않으면 아주 큰 값
static float box(const N&q,V o,V i,float far){float a=(q.lo.x-o.x)*i.x,b=(q.hi.x-o.x)*i.x,lo=std::min(a,b),hi=std::max(a,b);a=(q.lo.y-o.y)*i.y;b=(q.hi.y-o.y)*i.y;lo=std::max(lo,std::min(a,b));hi=std::min(hi,std::max(a,b));a=(q.lo.z-o.z)*i.z;b=(q.hi.z-o.z)*i.z;lo=std::max(lo,std::min(a,b));hi=std::min(hi,std::max(a,b));lo=std::max(lo,0.f);return hi>=lo&&lo<far?lo:1e30f;}
static float inv(float d){return 1.f/(std::fabs(d)<1e-8f?1e-8f:d);}
// 잎과 때 묻은 유리(2)는 빛의 몇 할만 막는다
static int hit(V o,V d,float&far,R&r,bool any){struct S{int q;float at;}st[96];int sp=0,got=-1;V i={inv(d.x),inv(d.y),inv(d.z)};st[sp++]={0,box(nodes[0],o,i,far)};
 // 가까운 상자부터 들여다보면 먼 쪽은 대부분 건너뛴다
 while(sp){S w0=st[--sp];if(w0.at>=far)continue;const N&q=nodes[w0.q];if(q.l>=0){float a=box(nodes[q.l],o,i,far),b=box(nodes[q.r],o,i,far);if(a<b){if(b<far)st[sp++]={q.r,b};st[sp++]={q.l,a};}else{if(a<far)st[sp++]={q.l,a};if(b<far)st[sp++]={q.r,b};}continue;}
  for(int k=q.s;k<q.s+q.m;k++){const T&x=t[k];V p=cross(d,x.f);float det=dot(x.e,p);if(std::fabs(det)<1e-12f)continue;float v=1/det;V s=o-x.a;float u=dot(s,p)*v;if(u<0||u>1)continue;V c=cross(s,x.e);float w=dot(d,c)*v;if(w<0||u+w>1)continue;float h=dot(x.f,c)*v;if(h<1e-3f||h>=far)continue;if(x.k==2&&r.f()>.45f)continue;far=h;got=k;if(any)return got;}}
 return got;}
int main(int n,char**a){ // model out sizes cells rays bounces nl lamps.. ns suns..
 FILE*f=fopen(a[1],"rb");float q[13];while(fread(q,4,13,f)==13){T x;x.a={q[0],q[1],q[2]};x.e=V{q[3],q[4],q[5]}-x.a;x.f=V{q[6],q[7],q[8]}-x.a;V c=cross(x.e,x.f);if(dot(c,c)<1e-14f)continue;x.n=unit(c)*-1.f;x.c={q[9],q[10],q[11]};x.k=int(q[12]+.5f);t.push_back(x);}fclose(f);
 int p=3;auto g=[&]{return (float)atof(a[p++]);};V size;size.x=g();size.y=g();size.z=g();int X=g(),Y=g(),Z=g(),rays=g(),bounces=g();int nl=g();struct L{V p;float r,d;};std::vector<L> lamps(nl);for(auto&l:lamps){l.p.x=g();l.p.y=g();l.p.z=g();l.r=g();l.d=g();}int ns=g();std::vector<V> suns(ns);for(auto&s:suns){s.x=g();s.y=g();s.z=g();}
 bool shift=p<n&&g()>0;std::vector<V> spots;if(p<n){FILE*e=fopen(a[p++],"rb");V v;while(fread(&v,4,3,e)==3)spots.push_back(v);fclose(e);X=spots.size();Y=Z=1;}
 for(size_t i=0;i<t.size();i++){id.push_back(i);mid.push_back(t[i].a+(t[i].e+t[i].f)*(1/3.f));}build(nodes,0,t.size(),3);{std::vector<T> u(t.size());for(size_t i=0;i<t.size();i++)u[i]=t[id[i]];t.swap(u);std::vector<int>().swap(id);std::vector<V>().swap(mid);}fprintf(stderr,"세모 %zu 마디 %zu\n",t.size(),nodes.size());
 // 묶음: 0 바깥 하늘, 1 천창, 2 등이 튕긴 몫, 3.. 해가 튕긴 몫. 칸마다 rgb, 방향 xyz, 그리고 끝에 벽 속 여부
 int G=3+ns;std::vector<float> out((size_t)X*Y*Z*(G*6+1));std::atomic<int> next{0};
 auto work=[&]{std::vector<V> sum(G),way(G);for(;;){int c=next++;if(c>=X*Y*Z)return;int ix=c%X,iy=c/X%Y,iz=c/X/Y;R r{(uint32_t)c*2654435761u+12345u};V o={(ix+.5f)*size.x/X,(iy+.5f)*size.y/Y,(iz+.5f)*size.z/Z};if(!spots.empty())o=spots[c];
  // 바닥이나 벽에 반쯤 묻힌 칸은 재는 점을 칸 안에서 트인 쪽으로 옮긴다. 그대로 재면 땅속의 어둠이 바닥에 번진다.
  if(shift){V cell={size.x/X,size.y/Y,size.z/Z},home=o;if(!spots.empty())cell=size;for(int go=0;go<4;go++){float nb=1e9,nf=1e9,wide=0;V db={0,0,0},df=db,dw=db;int behind=0;const int M=48;
   for(int i=0;i<M;i++){float h=1-2*(i+.5f)/M,u=2.3999632f*i,w=std::sqrt(1-h*h);V d={w*std::cos(u),h,w*std::sin(u)};float far=6;int k=hit(o,d,far,r,false);if(k<0){if(far>wide){wide=far;dw=d;}continue;}if(t[k].k==1||t[k].k==2)continue;if(t[k].k==0&&dot(t[k].n,d)>0){behind++;if(far<nb){nb=far;db=d;}}else{if(far<nf){nf=far;df=d;}if(far>wide){wide=far;dw=d;}}}
   V to=o;float lim=.3f*std::min(cell.x,std::min(cell.y,cell.z))/.75f;if(behind>M/4&&nb<1.2f)to=o+db*(nb+lim*.5f);else if(nf<lim&&nf<1e8f&&dot(df,dw)<.5f)to=o+dw*std::min(lim,wide*.5f);else break;
   V off=to-home;if(std::fabs(off.x)>.48f*cell.x||std::fabs(off.y)>.48f*cell.y||std::fabs(off.z)>.48f*cell.z)break;o=to;}}
  for(int k=0;k<G;k++)sum[k]=way[k]={0,0,0};int back=0;
  auto add=[&](int k,V l,V d){sum[k]=sum[k]+l;way[k]=way[k]+d*((l.x+l.y+l.z)/3);};
  float s0=r.f();int done=rays;
  for(int i=0;i<rays;i++){if(i==48&&back>24){done=i;break;}float h=1-2*(((i*2654435761u)>>8&0xffff)+.5f)/65536,u=6.2831853f*std::fmod(s0+i*.7548777f,1.f),w=std::sqrt(1-h*h);V d={w*std::cos(u),h,w*std::sin(u)},first=d,at=o,car={1,1,1};
   for(int b=0;b<=bounces;b++){float far=1e9;int k=hit(at,d,far,r,false);if(k<0){if(d.y>-.02f)add(0,car,first);break;}const T&x=t[k];
    if(x.k==1){add(1,car,first);break;}
    V m=x.n;if(dot(m,d)>0){if(b==0&&x.k==0){back++;}m=m*-1;}
    car=car*x.c;V z=at+d*far+m*.004f;
    for(auto&l:lamps){V e=l.p-z;float dd=std::sqrt(dot(e,e));if(dd>=l.r)continue;e=e*(1/dd);float c2=dot(e,m);if(c2<=0)continue;float nd=dd/l.r;nd*=nd;nd*=nd;nd=1-nd;float s=nd*nd*std::pow(std::max(dd,.05f),-l.d)*c2;add(2,car*s,first);}
    for(int s=0;s<ns;s++){float c2=dot(suns[s],m);if(c2<=0||suns[s].y<0)continue;float q2=1e9;if(hit(z,suns[s],q2,r,true)<0)add(3+s,car*c2,first);}
    float u1=r.f(),u2=6.2831853f*r.f();V tx=unit(std::fabs(m.y)>.9f?cross(m,V{1,0,0}):cross(m,V{0,1,0})),ty=cross(m,tx);float rr=std::sqrt(u1);d=unit(tx*(rr*std::cos(u2))+ty*(rr*std::sin(u2))+m*std::sqrt(1-u1));at=z;}}
  float*y=&out[(size_t)c*(G*6+1)];for(int k=0;k<G;k++){V s=sum[k]*(1.f/done),w=way[k]*(1.f/done);y[0]=s.x;y[1]=s.y;y[2]=s.z;y[3]=w.x;y[4]=w.y;y[5]=w.z;y+=6;}*y=back/(float)done;}};
 std::vector<std::thread> th;for(unsigned i=0;i<std::max(1u,std::thread::hardware_concurrency());i++)th.emplace_back(work);for(auto&x:th)x.join();
 f=fopen(a[2],"wb");fwrite(out.data(),4,out.size(),f);fclose(f);}
