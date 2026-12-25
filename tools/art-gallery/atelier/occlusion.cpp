// Bake a soft ambient contact term into vertex colors, with deterministic
// hemisphere samples. No light or shadow is baked from a preferred view.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
using namespace std;
struct P{float x,y,z;
 float dot(P b){return x*b.x+y*b.y+z*b.z;}
 P cross(P b){return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
};
struct Vertex{P v,n;};
struct Face{int a,b,c;};
int main(){
 int n,m;fread(&n,4,1,stdin);fread(&m,4,1,stdin);
 vector<Vertex> v(n);vector<Face> f(m);vector<P> p(n);
 fread(v.data(),sizeof(Vertex),n,stdin);fread(f.data(),sizeof(Face),m,stdin);
 constexpr int S=1300,K=68;
 vector<float> z(S*S),vis(n),tot(n);
 for(int k=0;k<K;k++){
  float t=2.399963*k,h=2*(k+.5f)/K-1,r=sqrt(1-h*h);
  P ray={r*cos(t),r*sin(t),h},u={-sin(t),cos(t),0},w=ray.cross(u);
  fill(z.begin(),z.end(),-100.f);
  for(int i=0;i<n;i++){
   P a=v[i].v;a.z-=1.4f;
   p[i]={S*.5f+180*a.dot(u),S*.5f+180*a.dot(w),a.dot(ray)};
  }
  for(auto id:f){
   P a=p[id.a],b=p[id.b],c=p[id.c];
   float dx=b.x-a.x,dy=b.y-a.y,ex=c.x-a.x,ey=c.y-a.y,det=dx*ey-dy*ex;
   if(abs(det)<.001)continue;
   int x0=min({a.x,b.x,c.x}),x1=max({a.x,b.x,c.x}),y0=min({a.y,b.y,c.y}),y1=max({a.y,b.y,c.y});
   for(int j=y0;j<=y1;j++)for(int i=x0;i<=x1;i++){
    float s=((i-a.x)*ey-(j-a.y)*ex)/det,l=(dx*(j-a.y)-dy*(i-a.x))/det;
    if(s>=0&&l>=0&&s+l<=1&&i>=0&&i<S&&j>=0&&j<S)z[j*S+i]=max(z[j*S+i],a.z+s*(b.z-a.z)+l*(c.z-a.z));
   }
  }
  for(int i=0;i<n;i++){
   float a=max(0.f,v[i].n.dot(ray));P b=p[i];tot[i]+=a;
   int x=round(b.x),y=round(b.y);
   if(x>=0&&y>=0&&x<S&&y<S&&z[y*S+x]<b.z+.005f/max(.24f,a))vis[i]+=a;
  }
 }
 for(int i=0;i<n;i++)vis[i]=.32f+.68f*vis[i]/max(.001f,tot[i]);
 fwrite(vis.data(),4,n,stdout);
}
