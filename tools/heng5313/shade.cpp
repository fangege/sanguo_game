#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
using namespace std;
struct Vec{float x,y,z;};
struct Tri{int a,b,c;};
int main(){
 int n,m;
 fread(&n,4,1,stdin);fread(&m,4,1,stdin);
 vector<Vec> p(n),q(n);vector<Tri> f(m);
 fread(p.data(),12,n,stdin);fread(f.data(),12,m,stdin);
 const int W=1024,S=32; vector<float> z(W*W),vis(n);
 for(int k=0;k<S;k++){
  fill(z.begin(),z.end(),-100.f);
  float a=2.399963*k,c=cos(a),s=sin(a),h=sqrt((k+.5f)/S),r=sqrt(1-h*h);
  for(int i=0;i<n;i++){
   auto t=p[i]; float x=c*t.x+s*t.y,y=-s*t.x+c*t.y,b=t.z-4;
   q[i]={W*.5f+47*x,W*.5f+47*(h*y-r*b),r*y+h*b};
  }
  for(auto t:f){
   auto A=q[t.a],B=q[t.b],C=q[t.c];
   float x=B.x-A.x,y=B.y-A.y,u=C.x-A.x,v=C.y-A.y,D=x*v-y*u;
   if(abs(D)<.001f)continue;
   int xb=max(0,(int)min({A.x,B.x,C.x})),xe=min(W-1,(int)max({A.x,B.x,C.x}));
   int yb=max(0,(int)min({A.y,B.y,C.y})),ye=min(W-1,(int)max({A.y,B.y,C.y}));
   for(int j=yb;j<=ye;j++)for(int i=xb;i<=xe;i++){
    float l=((i-A.x)*v-(j-A.y)*u)/D,b=((j-A.y)*x-(i-A.x)*y)/D;
    if(l>=0&&b>=0&&l+b<=1)z[j*W+i]=max(z[j*W+i],A.z+l*(B.z-A.z)+b*(C.z-A.z));
   }
  }
  for(int i=0;i<n;i++){auto t=q[i];int j=round(t.x)+W*round(t.y);
   if(j>=0&&j<W*W&&z[j]<t.z+.054f)vis[i]+=1.f/S;}
 }
 fwrite(vis.data(),4,n,stdout);
}
