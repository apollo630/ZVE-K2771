"""Shares of the CPU status codes in a capture of a logic analyser (own file format, header lines and "[Data Dpod start length]" blocks).
Channels 0 to 2 = /S0 to /S2, channel 3 = CLK. Usage: status-shares.py FILE"""
import re,sys,collections
def load(f):
    d=open(f,'rb').read(); pods={}; pos=0
    for m in iter(lambda:re.compile(rb'\[Data D(\d) (\d+) (\d+)\]\r?\n').search(d,pos),None):
        n=int(m.group(3)); pods.setdefault(int(m.group(1)),bytearray()).extend(d[m.end():m.end()+n]); pos=m.end()+n
    r=re.search(rb'RateStg=(.*)',d); print(r.group(1).decode().strip(),{k:len(v) for k,v in pods.items()}); return pods
if __name__=='__main__':
    p=load(sys.argv[1])[0]; n=len(p)
    print('full byte',collections.Counter(p).most_common())
    c=collections.Counter(x&7 for x in p)
    for k in range(8): print(f'S2S1S0={k:03b} {c[k]:7d} {100*c[k]/n:.3f}%')
    act=[i for i,x in enumerate(p) if x&7!=7]; g=[]
    for i in act:
        if g and i-g[-1][1]<300: g[-1][1]=i
        else: g.append([i,i])
    for a,b in g: print(a,b-a+1,collections.Counter(x&7 for x in p[a:b+1]).most_common())
