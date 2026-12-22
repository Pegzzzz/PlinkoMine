#!/bin/bash
# sheet.sh out.png size cols frames prefix... : quick contact sheet
python3 -I - "$@" <<'P'
import sys; sys.path.insert(0,'.'); import post,glob,os,fnmatch
out,size,cols,fr,*pre=sys.argv[1:]
o=os.environ['ART_OUT'];n=sorted(os.path.basename(x) for x in glob.glob(o+'/*') if any(fnmatch.fnmatch(os.path.basename(x),p) for p in pre))
print(' '.join(n));post.contact(n,out,int(size),int(cols),frames=None if fr=='all' else [int(x) for x in fr.split(',')])
P
