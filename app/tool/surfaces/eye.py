"""Cuts one eye out of MakeHuman's picture of two (CC0): python3 eye.py eyes_brown.png"""
import os,sys
from PIL import Image,ImageEnhance
im=Image.open(sys.argv[1]).convert('RGBA');bg=Image.new('RGBA',im.size,(214,204,197,255));bg.alpha_composite(im);c=(723,305);r=292
im=bg.convert('RGB').crop((c[0]-r,c[1]-r,c[0]+r,c[1]+r)).resize((256,256),Image.LANCZOS)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/surface/eye.jpg'),quality=90)
