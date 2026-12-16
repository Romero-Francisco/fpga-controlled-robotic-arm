# Plots the edges logged by tb_waveforms.vhd (edges.txt)
import os, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
d=os.path.expanduser('~/.fonts/poster')
if os.path.isdir(d):
    for f in os.listdir(d): fm.fontManager.addfont(os.path.join(d,f))
plt.rcParams.update({'font.family':['Lato','DejaVu Sans'],'font.size':26,'axes.linewidth':1.5,'pdf.fonttype':42})
navy='#093C71'; gray='#6D6E71'
ev={'s0':[],'s1':[],'s2':[],'s3':[],'btnU':[]}
for ln in open('edges.txt'):
    p=ln.split(); ev[p[1]].append((int(p[0])/1e6, 1 if "'1'" in p[-1] else 0))
def steps(e,tend):
    xs=[0];ys=[0]
    for t,v in e: xs+=[t,t]; ys+=[ys[-1],v]
    xs.append(tend); ys.append(ys[-1]); return xs,ys
fig,ax=plt.subplots(figsize=(12.6,5.2))
for i in range(4):
    xs,ys=steps([q for q in ev['s%d'%i] if q[0]<=45],45); off=(3-i)*1.6
    ax.plot(xs,[y+off for y in ys],color=navy,lw=3)
    ax.text(-0.8,off+0.4,f'servo[{i}]',ha='right',va='center',fontsize=24)
ax.annotate('',xy=(0,6.35),xytext=(20,6.35),arrowprops=dict(arrowstyle='<->',color=gray,lw=2.5))
ax.text(10,6.65,'20 ms period',ha='center',color=gray,fontsize=24)
ax.annotate('',xy=(20,5.9),xytext=(21.5,5.9),arrowprops=dict(arrowstyle='<->',color=gray,lw=2.5,shrinkA=0,shrinkB=0))
ax.text(22.2,5.75,'1.5 ms',ha='left',color=gray,fontsize=24)
ax.set_xlim(-0.5,45); ax.set_ylim(-0.4,7.3); ax.set_yticks([]); ax.set_xlabel('Time (ms)')
for s in ['top','right','left']: ax.spines[s].set_visible(False)
fig.tight_layout(); fig.savefig('../images/sim_pwm_period.png',dpi=150); plt.close(fig)
r=[t for t,v in ev['s0'] if v==1]; f=[t for t,v in ev['s0'] if v==0]; w=[]
for a in r:
    nf=[x for x in f if x>a]
    if nf: w.append((a,(nf[0]-a)*1000))
fig,(a1,a2)=plt.subplots(2,1,figsize=(12.6,6.6),sharex=True,gridspec_kw={'height_ratios':[1,3]})
xs,ys=steps(ev['btnU'],470); a1.plot(xs,ys,color=gray,lw=3); a1.set_yticks([0,1]); a1.set_ylabel('btnU',rotation=0,ha='right',va='center'); a1.set_ylim(-0.2,1.3)
tx=[a for a,_ in w]; wy=[b for _,b in w]
a2.step(tx+[470],wy+[wy[-1]],where='post',color=navy,lw=3)
a2.set_ylabel('servo[0] pulse (µs)'); a2.set_xlabel('Time (ms)'); a2.set_ylim(1480,1720); a2.set_xlim(0,470)
a2.grid(axis='y',color='#D9DDE3',lw=1)
for ax in (a1,a2):
    for s in ['top','right']: ax.spines[s].set_visible(False)
fig.tight_layout(); fig.savefig('../images/sim_button_step.png',dpi=150); plt.close(fig)
print('pulse widths (us):',wy[0],'->',round(max(wy)),'over',len(wy),'periods')
