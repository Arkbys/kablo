import re,os
s=open('KabloKesit.xcodeproj/project.pbxproj').read()
def tid(ad,uz): 
    for m in re.finditer(r'([0-9A-F]{24})(?: /\*[^*]*\*/)? = \{\s*isa = PBXNativeTarget;(.*?)productType',s,re.S):
        if f'name = {ad};' in m[2]: return m[1]
r=lambda a,u:f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{tid(a,u)}" BuildableName="{a}{u}" BlueprintName="{a}" ReferencedContainer="container:KabloKesit.xcodeproj"></BuildableReference>'
A,T=r('KabloKesit','.app'),r('Testler','.xctest')
d='KabloKesit.xcodeproj/xcshareddata/xcschemes';os.makedirs(d,exist_ok=True)
open(d+'/Bulut.xcscheme','w').write(f'<?xml version="1.0" encoding="UTF-8"?><Scheme version="1.7"><BuildAction><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{A}</BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug"><Testables><TestableReference skipped="NO">{T}</TestableReference></Testables></TestAction><LaunchAction buildConfiguration="Debug"><BuildableProductRunnable>{A}</BuildableProductRunnable></LaunchAction></Scheme>')
