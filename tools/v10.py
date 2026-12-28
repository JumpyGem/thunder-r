# Makes the V10 engine sounds in ../sounds from a recording of a toy lawn mower.
# Needs numpy and scipy. Run it inside this folder: python3 v10.py
import os, numpy as np, scipy.io.wavfile as wf, scipy.signal as sg
r=44100; rng=np.random.default_rng(4)
_,m=wf.read('mower.wav'); m=m/32768.; per=r//200
one=m[:len(m)//per*per].reshape(-1,per).mean(0); one-=one.mean(); one/=abs(one).max() # the mower's own note with all the rattle averaged away
def bp(x,lo,hi,o=2): return sg.sosfilt(sg.butter(o,[lo,hi],'band',fs=r,output='sos'),x)
def peak(x,f,q,db):
    A=10**(db/40); w=2*np.pi*f/r; a=np.sin(w)/2/q; b=np.array([1+a*A,-2*np.cos(w),1-a*A]); c=np.array([1+a/A,-2*np.cos(w),1-a/A]); return sg.lfilter(b/c[0],c/c[0],x)
def pipe(x,ms,fb,cut): # sound bouncing up and down an exhaust pipe, duller each time
    d=int(ms*r/1000); k=np.exp(-2*np.pi*cut/r); a=np.zeros(d+2); a[0]=1; a[1]=-k; a[d]+=fb*(1-k); return sg.lfilter([1,-k],a,x)
def engine(rpm,thr,bright,gaps=(54,90),pipes=(3.9,4.25),sing=1.0,bass=0.0):
    ph=np.cumsum(rpm)/r/120.; n=len(ph)
    ang=np.cumsum([0]+list(gaps)*5)[:10]/720. # ten cylinders, uneven gaps like a 90 degree V10
    vol=1+rng.normal(0,.035,10); bank=[np.zeros(n+4000),np.zeros(n+4000)]
    for c in range(10):
        want=np.arange(np.ceil(ph[0]-ang[c]),ph[-1]-ang[c])+ang[c]; at=np.interp(want,ph,np.arange(n))
        amp=vol[c]*(.35+.65*np.interp(at,np.arange(n),thr))*(1+rng.normal(0,.02,len(at)))
        i=at.astype(int); fr=at-i; b=bank[c%2]; np.add.at(b,i,amp*(1-fr)); np.add.at(b,i+1,amp*fr)
    # each firing is a short puff; harder pushes are sharper
    t=np.arange(int(.012*r))/r; puff=(np.exp(-t/.0011)-np.exp(-t/.00022)); puff-=np.exp(-((t-.0042)/.0016)**2)*puff.sum()/np.exp(-((t-.0042)/.0016)**2).sum()
    y=[sg.fftconvolve(b,puff)[:n] for b in bank]
    y=pipe(y[0],pipes[0],-.55,2600)+pipe(y[1],pipes[1],-.55,2600)
    y/=np.sqrt(np.mean(y**2)); 
    tone=np.interp((ph*5%1)*per,np.arange(per+1),np.append(one,one[0])); tone/=tone.std()  # the mower sings the main V10 note
    hi=np.clip((rpm-2500)/6000,0,1)
    z=y*(1-.25*hi)+tone*(.35+.75*hi)*sing
    z=np.tanh(z*(.55+.5*thr)*(1+.35*bright*hi))
    z=peak(z,180,.9,3-2*bright+bass); z=peak(z,1150,1.1,3+2*bright); z=peak(z,2700,1.3,3*bright+1)
    z=sg.sosfilt(sg.butter(2,55,'high',fs=r,output='sos'),z); z=sg.sosfilt(sg.butter(2,5200+2300*bright,fs=r,output='sos'),z)
    return z*(.38+.62*np.interp(np.arange(n),np.arange(n),thr))*(.6+.4*hi+.0)
POINTS=(1050,2300,3800,5600,7800)
KINDS={ # redline, brightness and what makes each one different
 "deep":(7200,.1,dict(pipes=(5.3,5.9),sing=.6,bass=4.0)),
 "road":(8200,.35,{}),
 "smooth":(8600,.6,dict(gaps=(72,72),pipes=(3.5,3.7),sing=1.15)),
 "scream":(9000,1.0,{}),
 "race":(9800,1.0,dict(gaps=(72,72),pipes=(2.7,2.9),sing=1.4,bass=-2.0))}
if __name__=='__main__':
    os.makedirs('../sounds',exist_ok=True)
    for nm,(top,br,kw) in KINDS.items():
        # one long take that holds each speed in turn, foot down and then foot off, so the levels match
        H=int(1.9*r); R=[];T=[];cuts=[]
        for t in (1.0,.12):
            for q in POINTS:
                q=q*top/9000 if q>1050 else q; cyc=round(r*120/q); q=r*120/cyc
                cuts.append((len(R)*H+int(.35*r),cyc*max(1,round(1.1*r/cyc)))); R.append(np.full(H,q)); T.append(np.full(H,t))
        z=engine(np.concatenate(R),np.concatenate(T),br,**kw); z=z/np.percentile(abs(z),99.95)*.85
        for i,(a,L) in enumerate(cuts):
            X=2000; o=z[a:a+L].copy(); u=np.linspace(0,1,X); o[:X]=o[:X]*u+z[a+L:a+L+X]*(1-u)
            wf.write('../sounds/v10_%s_%s%d.wav'%(nm,'on' if i<5 else 'off',i%5),r,(np.clip(o,-1,1)*32000).astype(np.int16))
            print(nm,i,round(r*120/ (r*120/R[i][0])),'level %.3f'%o.std(),'join %.3f of %.3f'%(abs(o[0]-o[-1]),abs(np.diff(o)).max()))
