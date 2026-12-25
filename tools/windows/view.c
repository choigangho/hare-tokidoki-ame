/* 창문 속 방 한 칸을 창밖에서 본 그림으로 뽑는 광선 추적기. make.py 가 컴파일해 부른다.
   겹침 나무와 광선 셈은 실내를 굽는 tools/rooms/light.c 의 것을 그대로 쓴다. */
#include "../rooms/light.c"

/* 재질의 무늬. make.py 의 KIND 와 같은 차례다. */
enum { PAINT,WOOD,TATAMI,TILE,CLOTH,GLOW,LEAF,PLANK,PAPER,PRINT,FLORAL,STEEL };
static const uint8_t *MAT; static const float *TINT;
static float room[4];            /* 폭, 높이, 깊이, 앞면에서 눈까지의 거리 */
static int wide,tall,rays;
static float *image; static float *deep;

static float hash(float x,float y){ float s=sinf(x*127.1f+y*311.7f)*43758.5453f; return s-floorf(s); }
static float value(float x,float y){ float i=floorf(x),j=floorf(y),a=x-i,b=y-j; a=a*a*(3-2*a); b=b*b*(3-2*b);
  return (hash(i,j)*(1-a)+hash(i+1,j)*a)*(1-b)+(hash(i,j+1)*(1-a)+hash(i+1,j+1)*a)*b; }
static float cut(float x){ return x-floorf(x); }

/* 자리(uv, m)에 맞는 색. 벽과 나무의 얼룩, 다다미 골, 타일 줄눈 */
static void paint(int t,float u,float v,float*c){
  const float*b=TINT+t*3; float k=1.f; int m=MAT[t];
  if(m==WOOD||m==PLANK){
    float lane=0; if(m==PLANK){ lane=floorf(v/.09f); float e=cut(v/.09f); if(e<.05f) k*=.55f; u+=lane*.73f; k*=.86f+.28f*hash(lane,floorf(u/.9f)); if(cut(u/.9f)<.006f) k*=.6f; }
    float g=value(u*1.7f+lane*9.f,v*46.f)*.6f+value(u*5.f,v*150.f+lane)*.4f; k*=.72f+.56f*g; }
  else if(m==TATAMI){ float x=cut(u/.88f),y=cut(v/1.76f); if(x<.034f||x>.966f){ c[0]=.030f;c[1]=.036f;c[2]=.030f; return; } if(y<.006f) k*=.6f;
    k*=.90f+.14f*sinf(v*420.f)+.16f*(value(u*70.f,v*4.f)-.5f); }
  else if(m==TILE){ float x=cut(u/.10f),y=cut(v/.10f); k=(x<.05f||y<.05f)?.62f:.93f+.12f*hash(floorf(u/.10f),floorf(v/.10f)); }
  else if(m==CLOTH){ k*=.84f+.30f*value(u*9.f,v*9.f); }
  else if(m==PAPER){ k*=.94f+.10f*value(u*14.f,v*14.f); }
  else if(m==LEAF){ k*=.70f+.6f*hash(floorf(u*31.f),floorf(v*17.f)); }
  else if(m==PRINT){ /* 글자처럼 보이는 줄. 읽히는 글자는 없다 */
    float y=cut(v*22.f),x=floorf(u*90.f); if(y>.35f&&y<.75f&&hash(x,floorf(v*22.f))>.42f) k=.35f; }
  else if(m==FLORAL){ float i=floorf(u*7.f),j=floorf(v*7.f),x=cut(u*7.f)-.3f-.4f*hash(i,j),y=cut(v*7.f)-.3f-.4f*hash(j,i+3.f); float r=sqrtf(x*x+y*y);
    if(r<.24f){ float w=hash(i+5.f,j); c[0]=w<.5f?.42f:.16f; c[1]=w<.5f?.10f:.20f; c[2]=w<.5f?.12f:.36f; return; } }
  else if(m==STEEL){ k*=.90f+.2f*value(u*3.f,v*60.f); }
  else k*=.90f+.20f*(value(u*2.3f,v*2.3f)*.6f+value(u*11.f,v*11.f)*.4f);
  for(int a=0;a<3;a++) c[a]=fminf(.9f,b[a]*k);
}

/* 한 줄기가 받아 오는 빛. got 의 앞 셋은 낮빛, 뒤 셋은 등 */
static void follow(const float*from,const float*way,uint32_t*s,float*got,float*far){
  float o[3],d[3],keep[3]={1,1,1}; memcpy(o,from,12); memcpy(d,way,12);
  for(int bounce=0;bounce<6;bounce++){
    Hit h; if(!trace(o,d,1e6f,&h,0)) return;
    int t=h.tri; const float*p=V+t*9; float e1[3],e2[3],n[3],q[3];
    for(int k=0;k<3;k++){ e1[k]=p[3+k]-p[k]; e2[k]=p[6+k]-p[k]; q[k]=o[k]+d[k]*h.t; }
    if(!bounce&&far) *far=-q[2];
    n[0]=e1[1]*e2[2]-e1[2]*e2[1]; n[1]=e1[2]*e2[0]-e1[0]*e2[2]; n[2]=e1[0]*e2[1]-e1[1]*e2[0];
    float l=1.f/sqrtf(dot(n,n)+1e-20f); if(dot(n,d)>0) l=-l; for(int k=0;k<3;k++) n[k]*=l;
    /* 등갓은 스스로 빛나면서 낮빛도 받는다. 되비친 길에서 만난 등은 이미 센 빛이라 더하지 않는다 */
    if(MAT[t]==GLOW){ if(bounce) return; for(int k=0;k<3;k++) got[3+k]+=TINT[t*3+k]*6.f; }
    float most=bounce?1.2f:1e6f; /* 등 바로 옆을 드물게 맞아 튀는 점을 누른다 */
    const float*w=TUV+t*6; float a=1-h.u-h.v,c[3]; paint(t,w[0]*a+w[2]*h.u+w[4]*h.v,w[1]*a+w[3]*h.u+w[5]*h.v,c);
    for(int k=0;k<3;k++){ keep[k]*=c[k]; o[k]=q[k]+n[k]*.0015f; }
    for(int j=0;j<lamp_count;j++){ const Lamp*L=lamps+j; float u=uni(s),v=uni(s),r[3]; Hit x;
      for(int k=0;k<3;k++) r[k]=L->o[k]+u*L->u[k]+v*L->v[k]-o[k];
      float r2=dot(r,r),len=sqrtf(r2); for(int k=0;k<3;k++) r[k]/=len;
      float to=dot(r,n),off=-dot(r,L->n); if(L->kind) off=fabsf(off)*.5f+.5f; if(to<=0||off<=0) continue;
      if(trace(o,r,len-.02f,&x,1)) continue;
      float f=to*off*L->area/(r2+(L->kind?.03f:.002f))/3.14159265f;
      if(MAT[t]==GLOW&&L->kind) continue;
      if(L->kind) for(int k=0;k<3;k++) got[3+k]+=fminf(keep[k]*L->rgb[k]*f,most); else { float z[3]; sky(r,z); for(int k=0;k<3;k++) got[k]+=keep[k]*z[k]*f; } }
    if(bounce>1){ float live=fmaxf(keep[0],fmaxf(keep[1],keep[2])); if(uni(s)>live) return; for(int k=0;k<3;k++) keep[k]/=live; }
    float ax[3]={0,1,0},t1[3],t2[3]; if(fabsf(n[1])>.9f){ ax[0]=1; ax[1]=0; }
    t1[0]=ax[1]*n[2]-ax[2]*n[1]; t1[1]=ax[2]*n[0]-ax[0]*n[2]; t1[2]=ax[0]*n[1]-ax[1]*n[0]; l=1.f/sqrtf(dot(t1,t1)); for(int k=0;k<3;k++) t1[k]*=l;
    t2[0]=n[1]*t1[2]-n[2]*t1[1]; t2[1]=n[2]*t1[0]-n[0]*t1[2]; t2[2]=n[0]*t1[1]-n[1]*t1[0];
    float u=uni(s),r=sqrtf(u),g=6.2831853f*uni(s),z=sqrtf(1-u); for(int k=0;k<3;k++) d[k]=t1[k]*r*cosf(g)+t2[k]*r*sinf(g)+n[k]*z;
  }
}
static void column(int y){
  for(int x=0;x<wide;x++){ uint32_t s=(uint32_t)(y*wide+x+1)*2654435761u; for(int k=0;k<4;k++) rnd(&s);
    float sum[6]={0};
    for(int i=-1;i<rays;i++){ float a=i<0?.5f:uni(&s),b=i<0?.5f:uni(&s),from[3],d[3];
      from[0]=(x+a)/wide*room[0]; from[1]=(1-(y+b)/tall)*room[1]; from[2]=-.0005f;
      d[0]=from[0]-room[0]*.5f; d[1]=from[1]-room[1]*.5f; d[2]=-room[3]; float l=1.f/sqrtf(dot(d,d)); for(int k=0;k<3;k++) d[k]*=l;
      float got[6]={0};
      if(i<0){ float z=room[2]; follow(from,d,&s,got,&z); deep[y*wide+x]=z; continue; }
      follow(from,d,&s,got,0); for(int k=0;k<6;k++) sum[k]+=fminf(got[k],12.f); }
    for(int k=0;k<6;k++) image[(y*wide+x)*6+k]=sum[k]/rays; } }
static void*lines(void*x){ (void)x; for(;;){ pthread_mutex_lock(&lock); int y=next_job++; pthread_mutex_unlock(&lock); if(y>=tall) return 0; column(y); } }

int view(const float*v,const float*uv,const float*tint,const uint8_t*mat,int tris,const Lamp*lp,int ln,const float*size,int w,int h,int samples,int threads,float*out,float*z){
  V=v; TUV=uv; TINT=tint; MAT=mat; lamps=lp; lamp_count=ln; memcpy(room,size,16); wide=w; tall=h; rays=samples; image=out; deep=z;
  order=malloc(tris*sizeof(int)); for(int i=0;i<tris;i++) order[i]=i; nodes=malloc(2*tris*sizeof(Node)); node_count=0; build(0,tris);
  next_job=0; pthread_t th[64]; for(int i=0;i<threads;i++) pthread_create(th+i,0,lines,0); for(int i=0;i<threads;i++) pthread_join(th[i],0);
  free(order); free(nodes); return node_count; }

/* 방의 면마다 받은 자리에서 보이는 색을 그대로 잰다. spots 는 자리 셋과 방향 셋 */
static const float *spots; static int spot_count;
static void*dabs(void*x){ (void)x; for(;;){ pthread_mutex_lock(&lock); int at=next_job; next_job+=256; pthread_mutex_unlock(&lock); if(at>=spot_count) return 0;
  for(int i=at;i<at+256&&i<spot_count;i++){ const float*p=spots+i*6; uint32_t s=(uint32_t)(i+1)*2654435761u; for(int k=0;k<4;k++) rnd(&s);
    float from[3],d[3],sum[6]={0}; for(int k=0;k<3;k++){ from[k]=p[k]+p[3+k]*.0012f; d[k]=-p[3+k]; }
    for(int j=0;j<rays;j++){ float got[6]={0}; follow(from,d,&s,got,0); for(int k=0;k<6;k++) sum[k]+=fminf(got[k],12.f); }
    for(int k=0;k<6;k++) image[i*6+k]=sum[k]/rays; } } }
int dab(const float*v,const float*uv,const float*tint,const uint8_t*mat,int tris,const Lamp*lp,int ln,const float*where,int count,int samples,int threads,float*out){
  V=v; TUV=uv; TINT=tint; MAT=mat; lamps=lp; lamp_count=ln; spots=where; spot_count=count; rays=samples; image=out;
  order=malloc(tris*sizeof(int)); for(int i=0;i<tris;i++) order[i]=i; nodes=malloc(2*tris*sizeof(Node)); node_count=0; build(0,tris);
  next_job=0; pthread_t th[64]; for(int i=0;i<threads;i++) pthread_create(th+i,0,dabs,0); for(int i=0;i<threads;i++) pthread_join(th[i],0);
  free(order); free(nodes); return node_count; }
