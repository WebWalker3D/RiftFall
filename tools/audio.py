# Copyright (c) 2026 Blaine Bouvier
# SPDX-License-Identifier: CPAL-1.0
#
# The contents of this file are subject to the Common Public Attribution License Version 1.0
# (the "License"); you may not use this file except in compliance with the License. You may
# obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
# based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
# cover use of software over a computer network and provide for limited attribution for the
# Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
# B.
# Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
# OF ANY KIND, either express or implied. See the License for the specific language governing
# rights and limitations under the License.
# The Original Code is Riftfall.
# The Original Developer is the Initial Developer.
# The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
# written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

"""Generate the score, physical impacts and electronic effects using NumPy and ffmpeg."""
from pathlib import Path
import subprocess
import numpy as np
dest=Path(__file__).resolve().parent.parent/'audio'
R=32000
r=np.random.default_rng(683)
def save(name,w):
    m=np.max(abs(w))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-ar',str(R),'-f','f32le','-ac',str(1 if w.ndim==1 else 2),'-i','pipe:0','-c:a','libvorbis','-q:a','5',str(dest/(name+'.ogg'))],input=(w*.84/m).astype('<f4').tobytes(),check=True)
t=np.arange(R*2)/R
def osc(hz):
    return np.sin(2*np.pi*np.cumsum(np.broadcast_to(hz,t.shape))/R)
def env(k=8):
    return np.exp(-t*k)
def noise(scale=1):
    n=r.normal(size=len(t))
    return np.convolve(n,np.ones(scale)/np.sqrt(scale),'same')
def fx(name,data,sec=.85):
    cut=int(R*sec)
    data=data[:cut].copy()
    data[-640:]*=np.linspace(1,0,640)
    data[:12]*=np.linspace(0,1,12)
    save(name,np.tanh(data))
for i,h in enumerate([110,64,194]):
    pulse=(osc(h+260*env(28))*env(12)+.25*noise(4)*env(25)+osc(500*env(14)+h*3)*env(18)*.55)
    if i==1:pulse+=.72*noise(7)*env(9)+osc(46+46*env(7))*env(5)
    if i==2:pulse+=osc(1800*env(9)+58)*env(7)+noise(21)*env(5)*.33
    fx('cast'+str(i),pulse*1.7+.2*np.roll(pulse,3000)+.14*np.roll(pulse,4900),1.3)
fx('hurt',noise(9)*env(9)+osc(50+152*env(27))*env(5))
fx('dash',noise(28)*np.sin(t*93)*env(6)+.3*osc(640*env(6)+60)*env(4))
fx('land',noise(9)*env(24)+osc(80+150*env(22))*env(15),.3)
fx('step',noise(18)*env(31)+.4*noise(2)*env(56)+.23*np.roll(noise(11)*env(28),1450),.28)
fx('charge',osc(40+400*t)*env(2)+.25*noise(11)*env(4),1.5)
fx('plasma',osc(100+580*env(9))*env(8)+noise(10)*env(16))
fx('claw',noise(5)*env(7)+.8*osc(66+210*env(15))*env(7))
fx('shatter',noise(6)*env(7)+.55*osc(1211)*env(19)+osc(50+96*env(11))*env(4),1.4)
fx('switch',noise()*env(60)+osc(270+1200*t)*env(11),.32)
fx('select',osc(600)*env(40)+.7*osc(1200)*env(50),.14)
fx('confirm',osc(80+250*env(45))*env(7)+.4*osc(1200)*env(21)+.25*noise(13)*env(9))
fx('pickup',sum(np.roll(osc(h)*env(10),i*1750) for i,h in enumerate([440,660,880])),.84)
fx('hit',osc(760)*env(26)+noise(3)*env(66),.16)
fx('death',noise(14)*env(3)+osc(41+120*env(6))*env(2)+.18*osc(123)*env(3),2)
save('engine',sum(osc(h)*v for h,v in [(38,1),(76,.53),(114,.28),(152,.19),(190,.25)])+.14*noise(20))
# 16 bars in D minor at 125 BPM. Synth bass, overdriven unison, metallic percussion and tape echo.
beat=int(.48*R)
n=beat*64
def score(name,heavy):
    out=np.zeros(n+R*3)
    roots=[0,0,-2,-2,-5,-5,-4,-4,0,0,3,3,-5,-5,-2,-1]
    for b in range(64):
        root=36.708*2**(roots[b//4]/12)
        def put(w,sub=0):
            i=int((b+sub)*beat)
            out[i:i+len(w)]+=w
        if heavy or b%4==0:
            put(1.1*osc(48+180*env(39))*env(8)+noise(2)*env(60)*.34)
        if heavy and b%2:
            put(noise(3)*env(14)*.61+osc(169+35*env(15))*env(20)*.48)
        for j in range(4):
            if heavy:
                put((noise()-noise(10)*.2)*env(51)*(.05 if j!=2 else .16),j/4)
            elif j==2: put(noise(3)*env(26)*.06,j/4)
            if j==0 or (heavy and (b%4,j) in [(0,3),(1,2),(2,2),(2,3),(3,2)]):
                h=root*(2 if b%4==3 and j==2 else 1)
                body=osc(h)*.7+.3*osc(h*2)+.21*osc(h*3.007)+.1*osc(h*6)
                put(np.tanh(body*(5 if heavy else 1.2))*env((9 if j else 5) if heavy else 2)*.61,j/4)
        if b%2==0:
            pad=sum(osc(root*h*.998)+osc(root*h*1.002) for h in [2,3,4,6])
            put(.075*pad*np.sin(t*np.pi*.5)**2)
        h=146.83*2**([12,7,14,15,12,7,10,3,12,7,14,15,19,12,10,7][b%16]/12)
        put((osc(h)+.4*osc(h*2.003)+.1*osc(h*3))*(1-env(40))*env(4)*.19,.5 if heavy else 0)
    out[:R*3]+=out[n:]
    out=out[:n]
    out=np.tanh(out+np.roll(out,int(beat*.75))*.24+np.roll(out,int(beat*1.5))*.12)
    save(name,np.stack([out+.15*np.roll(out,1703),out+.15*np.roll(out,2435)],axis=1))
score('eclipse',False)
score('breach',True)
