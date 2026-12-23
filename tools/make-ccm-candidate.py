import sys
# Writes <outdir>/simple/sc200pc.yaml with a scaled colour matrix.
if len(sys.argv) != 4:
    sys.exit("usage: make-ccm-candidate.py OUTDIR GREEN_SCALE SATURATION")
out,gs,sat=sys.argv[1],float(sys.argv[2]),float(sys.argv[3])
base={2700:[[1.30,-0.25,-0.05],[0,0.90,0],[-0.05,-0.25,1.30]],
      4800:[[1.25,-0.20,-0.05],[0,0.90,0],[-0.05,-0.20,1.25]],
      6500:[[1.20,-0.15,-0.05],[0,0.90,0],[-0.05,-0.15,1.20]]}
w=[0.299,0.587,0.114]
S=[[(1-sat)*w[j]+(sat if i==j else 0) for j in range(3)] for i in range(3)]
D=[1,gs,1]
mm=lambda A,B:[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
y=["# SPDX-License-Identifier: CC0-1.0",f"# Candidate: old SC200PC CCM, green x{gs}, saturation x{sat} (luma-preserving)",
   "%YAML 1.1","---","version: 1","algorithms:","  - BlackLevel:","      blackLevel: 4096","  - Awb:","  - Ccm:","      ccms:"]
for ct,C in base.items():
    C=[[D[i]*C[i][j] for j in range(3)] for i in range(3)]
    M=mm(S,C); f=lambda r:", ".join("%6.3f"%v for v in r)
    y+= [f"        - ct: {ct}", f"          ccm: [ {f(M[0])},", f"                 {f(M[1])},", f"                 {f(M[2])} ]"]
y+=["  - Adjust:","  - Agc:","..."]
import os; os.makedirs(out+"/simple",exist_ok=True); open(out+"/simple/sc200pc.yaml","w").write("\n".join(y)+"\n")
