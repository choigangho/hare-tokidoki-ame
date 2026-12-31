// 세모꼴 뭉치에 빛줄을 쏘고, 점에서 가장 가까운 면(방향이 비슷한 것만 고를 수도 있음)을 찾는다. match.py 가 부른다.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include <thread>
struct V{float x,y,z;};
static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};} static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};} static V operator*(V a,float s){return{a.x*s,a.y*s,a.z*s};}
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
struct T{V a,b,c,n;int id;}; struct N{V lo,hi;int l,r,s,e;};
struct B{std::vector<T> t;std::vector<N> n;};
static float ax(V v,int k){return k==0?v.x:k==1?v.y:v.z;}
static int make(B&b,int s,int e){N q;q.lo={1e9,1e9,1e9};q.hi={-1e9,-1e9,-1e9};V cl=q.lo,ch=q.hi;
 for(int i=s;i<e;i++){for(V p:{b.t[i].a,b.t[i].b,b.t[i].c}){q.lo={std::min(q.lo.x,p.x),std::min(q.lo.y,p.y),std::min(q.lo.z,p.z)};q.hi={std::max(q.hi.x,p.x),std::max(q.hi.y,p.y),std::max(q.hi.z,p.z)};}
  V c=(b.t[i].a+b.t[i].b+b.t[i].c)*(1/3.f);cl={std::min(cl.x,c.x),std::min(cl.y,c.y),std::min(cl.z,c.z)};ch={std::max(ch.x,c.x),std::max(ch.y,c.y),std::max(ch.z,c.z)};}
 q.s=s;q.e=e;q.l=q.r=-1;int me=b.n.size();b.n.push_back(q);V d=ch-cl;int k=d.x>d.y?(d.x>d.z?0:2):(d.y>d.z?1:2);
 if(e-s>6&&ax(d,k)>1e-6f){int m=(s+e)/2;std::nth_element(b.t.begin()+s,b.t.begin()+m,b.t.begin()+e,[k](const T&p,const T&q){return ax(p.a,k)+ax(p.b,k)+ax(p.c,k)<ax(q.a,k)+ax(q.b,k)+ax(q.c,k);});
  int l=make(b,s,m);int r=make(b,m,e);b.n[me].l=l;b.n[me].r=r;}return me;}
static float tri(V p,const T&t){V a=t.a,ab=t.b-a,ac=t.c-a,ap=p-a;float d1=dot(ab,ap),d2=dot(ac,ap);auto D=[&](V q){V r=p-q;return dot(r,r);};
 if(d1<=0&&d2<=0)return D(a);V bp=p-t.b;float d3=dot(ab,bp),d4=dot(ac,bp);if(d3>=0&&d4<=d3)return D(t.b);float vc=d1*d4-d3*d2;if(vc<=0&&d1>=0&&d3<=0)return D(a+ab*(d1/(d1-d3)));
 V cp=p-t.c;float d5=dot(ab,cp),d6=dot(ac,cp);if(d6>=0&&d5<=d6)return D(t.c);float vb=d5*d2-d1*d6;if(vb<=0&&d2>=0&&d6<=0)return D(a+ac*(d2/(d2-d6)));
 float va=d3*d6-d5*d4;if(va<=0&&d4-d3>=0&&d5-d6>=0)return D(t.b+(t.c-t.b)*((d4-d3)/((d4-d3)+(d5-d6))));float k=1/(va+vb+vc);return D(a+ab*(vb*k)+ac*(vc*k));}
static float gap(const N&n,V p){float x=std::max({n.lo.x-p.x,0.f,p.x-n.hi.x}),y=std::max({n.lo.y-p.y,0.f,p.y-n.hi.y}),z=std::max({n.lo.z-p.z,0.f,p.z-n.hi.z});return x*x+y*y+z*z;}
template<class F>static void spread(int n,F f){std::vector<std::thread> w;int k=4;for(int j=0;j<k;j++)w.emplace_back([=]{for(int i=j;i<n;i+=k)f(i);});for(auto&t:w)t.join();}
extern "C"{
void* build(const float*v,int n){B*b=new B;b->t.reserve(n);for(int i=0;i<n;i++){const float*p=v+i*9;T t;t.a={p[0],p[1],p[2]};t.b={p[3],p[4],p[5]};t.c={p[6],p[7],p[8]};V c=cross(t.b-t.a,t.c-t.a);float l=std::sqrt(dot(c,c));if(l<1e-9f)continue;t.n=c*(1/l);t.id=i;b->t.push_back(t);}make(*b,0,b->t.size());return b;}
// 빛줄: 맞은 거리와 면 번호(없으면 -1)
void shoot(void*h,const float*o,const float*d,int n,float far,float*out,int*id){B&b=*(B*)h;spread(n,[&b,o,d,far,out,id](int i){V p={o[i*3],o[i*3+1],o[i*3+2]},r={d[i*3],d[i*3+1],d[i*3+2]};V q={1/(r.x==0?1e-12f:r.x),1/(r.y==0?1e-12f:r.y),1/(r.z==0?1e-12f:r.z)};float best=far;int hit=-1;int st[96],k=0;st[k++]=0;
 while(k){const N&m=b.n[st[--k]];float a0=(m.lo.x-p.x)*q.x,a1=(m.hi.x-p.x)*q.x,b0=(m.lo.y-p.y)*q.y,b1=(m.hi.y-p.y)*q.y,c0=(m.lo.z-p.z)*q.z,c1=(m.hi.z-p.z)*q.z;
  float s=std::max({std::min(a0,a1),std::min(b0,b1),std::min(c0,c1),0.f}),e=std::min({std::max(a0,a1),std::max(b0,b1),std::max(c0,c1),best});if(s>e)continue;
  if(m.l>=0){st[k++]=m.l;st[k++]=m.r;continue;}
  for(int j=m.s;j<m.e;j++){const T&t=b.t[j];V e1=t.b-t.a,e2=t.c-t.a,pv=cross(r,e2);float det=dot(e1,pv);if(std::fabs(det)<1e-12f)continue;float in=1/det;V tv=p-t.a;float u=dot(tv,pv)*in;if(u<0||u>1)continue;V qv=cross(tv,e1);float v=dot(r,qv)*in;if(v<0||u+v>1)continue;float w=dot(e2,qv)*in;if(w>1e-3f&&w<best){best=w;hit=t.id;}}}
 out[i]=best;id[i]=hit;});}
// 가장 가까운 면까지의 거리. same>0 이면 면의 방향이 그만큼 비슷한 것만
void near_(void*h,const float*o,const float*d,int n,float far,float same,float*out,int*id){B&b=*(B*)h;spread(n,[&b,o,d,far,same,out,id](int i){V p={o[i*3],o[i*3+1],o[i*3+2]},r={d[i*3],d[i*3+1],d[i*3+2]};float best=far*far;int hit=-1;int st[96],k=0;st[k++]=0;
 while(k){const N&m=b.n[st[--k]];if(gap(m,p)>=best)continue;if(m.l>=0){float x=gap(b.n[m.l],p),y=gap(b.n[m.r],p);if(x<y){st[k++]=m.r;st[k++]=m.l;}else{st[k++]=m.l;st[k++]=m.r;}continue;}
  for(int j=m.s;j<m.e;j++){const T&t=b.t[j];if(same>0&&std::fabs(dot(t.n,r))<same)continue;float w=tri(p,t);if(w<best){best=w;hit=t.id;}}}
 out[i]=std::sqrt(best);id[i]=hit;});}
}
