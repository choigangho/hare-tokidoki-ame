/* 실내의 간접광을 재는 작은 광선 추적기. tools/rooms/make.py 가 컴파일해 부른다.
   낮빛(창), 형광등, 창으로 드는 해, 뒷방 전구를 따로 잰다. */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>

typedef struct { float lo[3],hi[3]; int a,b,n; } Node;   /* n>0 이면 잎, a 부터 n 개 */
/* kind: 0 하늘이 보이는 창, 1 등, 2 따로 켜는 등(뒷방 전구·가마 불), 3 젖빛 유리 */
#define GLARE 2.5f
typedef struct { float o[3],u[3],v[3],n[3]; float area; int kind; float rgb[3]; } Lamp;

static const float *V; static const float *TUV; static const float *ALB; static const uint8_t *THIN;
static int *order; static Node *nodes; static int node_count;
static const float *texels; static int texel_count,W,H;
static const Lamp *lamps; static int lamp_count;
static float sun[3];
#define N 13
static float *light; /* H*W*N: 낮 3, 등 3, 해 3, 안전등 1(E/pi), 빛이 오는 쪽 3(밝기를 곱해 더한 방향) */
static float *fresh,*direct; static uint8_t *state; /* direct: 창과 등에서 바로 오는 빛. 한 번만 잰다 */
static int spp,pass_index,fine;

static float centroid(int t,int k){ return (V[t*9+k]+V[t*9+3+k]+V[t*9+6+k])/3.f; }
static int axis_now;
static int by_axis(const void*a,const void*b){ float d=centroid(*(int*)a,axis_now)-centroid(*(int*)b,axis_now); return (d>0)-(d<0); }

static float area(const float*a,const float*b){ float x=b[0]-a[0],y=b[1]-a[1],z=b[2]-a[2]; return x*y+y*z+z*x; }
static int build(int a,int n){
  int id=node_count++; Node nd; nd.n=0;
  for(int k=0;k<3;k++){nd.lo[k]=1e9f;nd.hi[k]=-1e9f;}
  float lo[3]={1e9f,1e9f,1e9f},hi[3]={-1e9f,-1e9f,-1e9f};
  for(int i=a;i<a+n;i++){ int t=order[i]; for(int k=0;k<3;k++){ for(int j=0;j<3;j++){ float q=V[t*9+j*3+k]; if(q<nd.lo[k])nd.lo[k]=q; if(q>nd.hi[k])nd.hi[k]=q; }
      float c=centroid(t,k); if(c<lo[k])lo[k]=c; if(c>hi[k])hi[k]=c; } }
  if(n<=4){ nd.a=a; nd.n=n; nd.b=0; nodes[id]=nd; return id; }
  /* 칸 16개로 나눠 표면적이 가장 작아지는 자리에서 가른다 */
  float best=1e30f; int m=0,cut=0; axis_now=0;
  for(int k=0;k<3;k++){ float w=hi[k]-lo[k]; if(w<1e-4f) continue; int num[16]={0}; float a0[16][3],a1[16][3]; for(int q=0;q<16;q++) for(int j=0;j<3;j++){a0[q][j]=1e9f;a1[q][j]=-1e9f;}
    for(int i=a;i<a+n;i++){ int t=order[i],q=(int)((centroid(t,k)-lo[k])/w*15.999f); q=q<0?0:q>15?15:q; num[q]++; for(int j=0;j<9;j++){ float p=V[t*9+j]; if(p<a0[q][j%3])a0[q][j%3]=p; if(p>a1[q][j%3])a1[q][j%3]=p; } }
    float right[16]; float b0[3]={1e9f,1e9f,1e9f},b1[3]={-1e9f,-1e9f,-1e9f}; int c=0;
    for(int q=15;q>0;q--){ c+=num[q]; for(int j=0;j<3;j++){ if(a0[q][j]<b0[j])b0[j]=a0[q][j]; if(a1[q][j]>b1[j])b1[j]=a1[q][j]; } right[q]=c?c*area(b0,b1):0; }
    for(int j=0;j<3;j++){b0[j]=1e9f;b1[j]=-1e9f;} c=0;
    for(int q=0;q<15;q++){ c+=num[q]; for(int j=0;j<3;j++){ if(a0[q][j]<b0[j])b0[j]=a0[q][j]; if(a1[q][j]>b1[j])b1[j]=a1[q][j]; } if(!c||c==n) continue; float f=c*area(b0,b1)+right[q+1]; if(f<best){best=f;axis_now=k;cut=q;m=c;} } }
  if(!m){ qsort(order+a,n,sizeof(int),by_axis); m=n/2; }
  else { float w=hi[axis_now]-lo[axis_now]; int i=a,j=a+n-1; while(i<=j){ if((int)((centroid(order[i],axis_now)-lo[axis_now])/w*15.999f)<=cut) i++; else { int t=order[i]; order[i]=order[j]; order[j--]=t; } } m=i-a;
    /* 반올림 때문에 한쪽으로 다 몰리면 반으로 가른다 */
    if(m<1||m>=n){ qsort(order+a,n,sizeof(int),by_axis); m=n/2; } }
  nodes[id]=nd; int l=build(a,m); int r=build(a+m,n-m); nodes[id].a=l; nodes[id].b=r; return id;
}

typedef struct { float t,u,v; int tri; } Hit;
static int trace(const float*o,const float*d,float far,Hit*hit,int any){
  float inv[3]; for(int k=0;k<3;k++) inv[k]=1.f/(fabsf(d[k])<1e-9f?1e-9f:d[k]);
  int stack[128],top=0; stack[top++]=0; hit->tri=-1; hit->t=far;
  while(top){ const Node*nd=&nodes[stack[--top]]; float a=1e-4f,b=hit->t;
    for(int k=0;k<3;k++){ float p=(nd->lo[k]-1e-5f-o[k])*inv[k],q=(nd->hi[k]+1e-5f-o[k])*inv[k]; if(p>q){float s=p;p=q;q=s;} if(p>a)a=p; if(q<b)b=q; }
    if(a>b) continue;
    if(!nd->n){ const Node*l=&nodes[nd->a],*r=&nodes[nd->b]; float f=0; for(int k=0;k<3;k++) f+=d[k]*(l->lo[k]+l->hi[k]-r->lo[k]-r->hi[k]);
      stack[top++]=f>0?nd->a:nd->b; stack[top++]=f>0?nd->b:nd->a; continue; }
    for(int i=nd->a;i<nd->a+nd->n;i++){ int t=order[i]; const float*p=V+t*9; float e1[3],e2[3],s[3],h[3],q[3];
      for(int k=0;k<3;k++){e1[k]=p[3+k]-p[k];e2[k]=p[6+k]-p[k];s[k]=o[k]-p[k];}
      h[0]=d[1]*e2[2]-d[2]*e2[1];h[1]=d[2]*e2[0]-d[0]*e2[2];h[2]=d[0]*e2[1]-d[1]*e2[0];
      float det=e1[0]*h[0]+e1[1]*h[1]+e1[2]*h[2]; if(fabsf(det)<1e-12f) continue; float f=1.f/det;
      float u=f*(s[0]*h[0]+s[1]*h[1]+s[2]*h[2]); if(u<0||u>1) continue;
      q[0]=s[1]*e1[2]-s[2]*e1[1];q[1]=s[2]*e1[0]-s[0]*e1[2];q[2]=s[0]*e1[1]-s[1]*e1[0];
      float v=f*(d[0]*q[0]+d[1]*q[1]+d[2]*q[2]); if(v<0||u+v>1) continue;
      float r=f*(e2[0]*q[0]+e2[1]*q[1]+e2[2]*q[2]);
      if(r>1e-4f&&r<hit->t){ hit->t=r; hit->u=u; hit->v=v; hit->tri=t; if(any) return 1; } } }
  return hit->tri>=0;
}
static uint32_t rnd(uint32_t*s){ uint32_t x=*s; x^=x<<13;x^=x>>17;x^=x<<5; return *s=x; }
static float uni(uint32_t*s){ return (rnd(s)>>8)*(1.f/16777216.f); }
static float dot(const float*a,const float*b){ return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]; }

/* 창밖 하늘과 마을의 밝기. 위쪽 하늘이 밝고 아래 지붕과 나무는 어둡다. */
static void sky(const float*d,float*c){ float y=d[1]; if(y>0){ float k=1.f-.25f*y; c[0]=.93f*k;c[1]=.985f*k;c[2]=1.06f*k; } else { float k=.36f+.3f*expf(y*9.f); c[0]=.96f*k;c[1]=.99f*k;c[2]=.93f*k; } }

static void shade(int i){
  const float*T=texels+i*8; int px=(int)T[0],py=(int)T[1]; const float*n=T+5; float*out=fresh+(py*W+px)*N; float acc[N]={0};
  float o[3]; for(int k=0;k<3;k++) o[k]=T[2+k]+n[k]*.0015f;
  uint32_t s=(uint32_t)(i*2654435761u)^((pass_index+1)*0x9E3779B9u); for(int k=0;k<4;k++) rnd(&s);
  float t1[3],t2[3]; float ref[3]={0,1,0}; if(fabsf(n[1])>.9f){ref[0]=1;ref[1]=0;}
  t1[0]=ref[1]*n[2]-ref[2]*n[1];t1[1]=ref[2]*n[0]-ref[0]*n[2];t1[2]=ref[0]*n[1]-ref[1]*n[0]; float l=1.f/sqrtf(dot(t1,t1)); for(int k=0;k<3;k++)t1[k]*=l;
  t2[0]=n[1]*t1[2]-n[2]*t1[1];t2[1]=n[2]*t1[0]-n[0]*t1[2];t2[2]=n[0]*t1[1]-n[1]*t1[0];
  Hit h; int back=0;
  if(pass_index) memcpy(acc,direct+i*N,sizeof acc); else {
  /* 창과 등에서 바로 오는 빛 */
  int close=0;
  /* 창틀처럼 창에 바싹 붙은 곳은 창을 나눠 재면 점점이 튄다. 반구를 훑어 밖으로 나가는 빛을 센다 */
  for(int j=0;j<lamp_count&&!close;j++){ const Lamp*L=lamps+j; if(L->kind) continue; float q[3]; for(int k=0;k<3;k++) q[k]=o[k]-L->o[k]; float u=dot(q,L->u)/dot(L->u,L->u),v=dot(q,L->v)/dot(L->v,L->v); close=fabsf(dot(q,L->n))<.45f&&u>-.12f&&u<1.12f&&v>-.12f&&v<1.12f; }
  if(close){ int g=fine?24:10; for(int a=0;a<g;a++) for(int b=0;b<g;b++){ float u=(a+uni(&s))/g,p=6.2831853f*(b+uni(&s))/g,r=sqrtf(u),z=sqrtf(1-u),d[3],q[3]; for(int k=0;k<3;k++) d[k]=t1[k]*r*cosf(p)+t2[k]*r*sinf(p)+n[k]*z; if(trace(o,d,1e6f,&h,1)) continue; sky(d,q); for(int k=0;k<3;k++){ acc[k]+=q[k]/(g*g); acc[10+k]+=d[k]*q[1]/(g*g); } } }
  for(int j=0;j<lamp_count;j++){ const Lamp*L=lamps+j; if(close&&!L->kind) continue; float mid[3],to=0; for(int k=0;k<3;k++){mid[k]=L->o[k]+.5f*(L->u[k]+L->v[k])-o[k];to+=mid[k]*n[k];}
    float reach=sqrtf(dot(L->u,L->u))+sqrtf(dot(L->v,L->v)); if(to<-reach) continue;
    int g=L->kind==0||L->kind==3?(fine?11:5):(fine?9:3); for(int a=0;a<g;a++) for(int b=0;b<g;b++){
      float u=(a+uni(&s))/g,v=(b+uni(&s))/g,d[3]; for(int k=0;k<3;k++) d[k]=L->o[k]+u*L->u[k]+v*L->v[k]-o[k];
      float r2=dot(d,d),r=sqrtf(r2); for(int k=0;k<3;k++)d[k]/=r; float c=dot(d,n),e=-dot(d,L->n); if(L->kind==2) e=fabsf(e)*.5f+.5f; if(c<=0||e<=0) continue;
      if(trace(o,d,r-.012f,&h,1)) continue;
      /* 등에 바싹 붙은 천장이 타 버리면 되비친 빛이 벽에 점으로 튄다 */ float w=c*e*L->area/(r2+(L->kind==1?.03f:.0004f))/(g*g)/3.14159265f;
      float lum=L->kind==0?1.f:L->kind==2?L->rgb[0]:.3f*L->rgb[0]+.6f*L->rgb[1]+.1f*L->rgb[2]; for(int k=0;k<3;k++) acc[10+k]+=d[k]*lum*w;
      if(L->kind==0){ float q[3]; sky(d,q); for(int k=0;k<3;k++) acc[k]+=q[k]*w; } else if(L->kind==3) for(int k=0;k<3;k++) acc[k]+=L->rgb[k]*w; else if(L->kind==1) for(int k=0;k<3;k++) acc[3+k]+=L->rgb[k]*w; else acc[9]+=w*L->rgb[0]; } }
  /* 해. 조금씩 흔들어 그림자 가장자리를 부드럽게 한다 */
  { float c=dot(sun,n); if(c>0){ int hit=0,m=24; for(int a=0;a<m;a++){ float d[3]; for(int k=0;k<3;k++) d[k]=sun[k]+(uni(&s)-.5f)*.012f; float q=1.f/sqrtf(dot(d,d)); for(int k=0;k<3;k++)d[k]*=q; if(!trace(o,d,1e6f,&h,1)) hit++; } float e=c*hit/m; acc[6]+=e; acc[7]+=e; acc[8]+=e; } }
  memcpy(direct+i*N,acc,sizeof acc); }
  /* 벽과 가구에서 되비치는 빛 */
  int g=(int)sqrtf((float)spp); float inv=1.f/(g*g);
  for(int a=0;a<g;a++) for(int b=0;b<g;b++){ float u=(a+uni(&s))/g,v=(b+uni(&s))/g,r=sqrtf(u),p=6.2831853f*v,z=sqrtf(1-u),d[3]; for(int k=0;k<3;k++) d[k]=t1[k]*r*cosf(p)+t2[k]*r*sinf(p)+n[k]*z;
    if(!trace(o,d,1e6f,&h,0)) continue; int t=h.tri; const float*q=V+t*9; float e1[3],e2[3],m[3]; for(int k=0;k<3;k++){e1[k]=q[3+k]-q[k];e2[k]=q[6+k]-q[k];}
    m[0]=e1[1]*e2[2]-e1[2]*e2[1];m[1]=e1[2]*e2[0]-e1[0]*e2[2];m[2]=e1[0]*e2[1]-e1[1]*e2[0];
    if(dot(m,d)>0){ if(!THIN[t]&&h.t<2.f) back++; if(!THIN[t]) continue; }
    const float*uv=TUV+t*6; float w0=1-h.u-h.v; int x=(int)((uv[0]*w0+uv[2]*h.u+uv[4]*h.v)*W),y=(int)((uv[1]*w0+uv[3]*h.u+uv[5]*h.v)*H);
    if(x<0)x=0; if(x>=W)x=W-1; if(y<0)y=0; if(y>=H)y=H-1; const float*L=light+(y*W+x)*N; const float*c=ALB+t*3;
    /* 전구 바로 옆 갓 안쪽은 작고 아주 밝아서 드물게 맞으면 얼룩이 된다. 되비침에서는 밝기를 눌러 준다 */
    for(int k=0;k<9;k++) acc[k]+=(k>2&&k<6?fminf(L[k],GLARE):L[k])*c[k%3]*inv; acc[9]+=fminf(L[9],GLARE)*c[0]*inv;
    float lum=(L[1]+fminf(L[4],GLARE)+fminf(L[9],GLARE))*c[1]*inv; for(int k=0;k<3;k++) acc[10+k]+=d[k]*lum; }
  memcpy(out,acc,sizeof acc); state[py*W+px]= back>g*g*.22f?2:1;
}
static int next_job; static pthread_mutex_t lock=PTHREAD_MUTEX_INITIALIZER;
static void*work(void*x){ (void)x; for(;;){ pthread_mutex_lock(&lock); int a=next_job; next_job+=2048; pthread_mutex_unlock(&lock); if(a>=texel_count) return 0; int b=a+2048<texel_count?a+2048:texel_count; for(int i=a;i<b;i++) shade(i); } }

/* 묻힌 칸은 이웃한 성한 칸의 값으로 채운다. 다른 물체의 칸으로 번지지 않게 owner 로 가린다. */
static void heal(const int*owner){ for(int turn=0;turn<40;turn++){ int left=0; for(int y=0;y<H;y++) for(int x=0;x<W;x++){ int i=y*W+x; if(state[i]!=2) continue; float sum[N]={0}; int c=0;
      static const int D[4][2]={{1,0},{-1,0},{0,1},{0,-1}}; for(int k=0;k<4;k++){ int u=x+D[k][0],v=y+D[k][1]; if(u<0||v<0||u>=W||v>=H) continue; int j=v*W+u; if(owner[j]!=owner[i]||(state[j]!=1&&state[j]!=3)) continue; for(int q=0;q<N;q++)sum[q]+=fresh[j*N+q]; c++; }
      if(c){ for(int q=0;q<N;q++) fresh[i*N+q]=sum[q]/c; state[i]=4; } else left++; }
    for(int i=0;i<W*H;i++) if(state[i]==4) state[i]=3; if(!left) break; } }

/* base 에는 등과 해에서 바로 온 빛만, sound 에는 묻히지 않은 칸을 적는다. 잡티는 되비친 빛(out-base)에만 있다. */
int bake(const float*v,const float*uv,const float*alb,const uint8_t*thin,int tris,const float*tx,int tn,const int*owner,int w,int h,const Lamp*lp,int ln,const float*sd,int samples,int passes,int threads,float*out,float*base,uint8_t*sound){
  V=v;TUV=uv;ALB=alb;THIN=thin;texels=tx;texel_count=tn;W=w;H=h;lamps=lp;lamp_count=ln;memcpy(sun,sd,12);light=out;
  order=malloc(tris*sizeof(int)); for(int i=0;i<tris;i++)order[i]=i; nodes=malloc(2*tris*sizeof(Node)); node_count=0; build(0,tris);
  fine=samples>=256; direct=malloc((size_t)tn*N*4); fresh=calloc((size_t)w*h*N,4); state=calloc((size_t)w*h,1); memset(out,0,(size_t)w*h*N*4);
  for(int p=0;p<passes;p++){ pass_index=p; spp=p==passes-1?samples:samples/4; next_job=0; pthread_t th[64]; for(int i=0;i<threads;i++)pthread_create(th+i,0,work,0); for(int i=0;i<threads;i++)pthread_join(th[i],0); heal(owner); memcpy(out,fresh,(size_t)w*h*N*4); }
  for(int i=0;i<tn;i++) memcpy(base+((int)tx[i*8+1]*w+(int)tx[i*8])*N,direct+i*N,N*sizeof(float));
  for(int i=0;i<w*h;i++) sound[i]=state[i]==1;
  free(order);free(nodes);free(direct);free(fresh);free(state); return node_count; }
