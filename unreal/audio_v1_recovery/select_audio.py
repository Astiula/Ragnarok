"""Reference resolver (plain Python). Use same behavior in UE C++/Blueprint.
Returns relative paths; only a caller can play them. No engine dependency."""
import json, random
from pathlib import Path
class AudioSelector:
 def __init__(self,root,seed=None):
  self.root=Path(root);self.manifest=json.loads((self.root/'audio_manifest.json').read_text(encoding='utf-8'));self.rng=random.Random(seed);self.last={};self.missing_locales=set()
 def _pick(self,key,items):
  if not items:return None
  allowed=[x for x in items if x!=self.last.get(key)] or items
  result=self.rng.choice(allowed);self.last[key]=result;return result
 def voice(self,character,event,locale='pl',norwegian=True):
  character=character.lower();character=self.manifest['aliases'].get(character,character)
  if isinstance(character,list):character=self.rng.choice(character)
  lang=locale.lower().replace('_','-').split('-')[0]
  if lang not in self.manifest['locales']:self.missing_locales.add(locale);lang='en'
  if norwegian and event in self.manifest['locale_policy']['norwegian_allowed_events'] and self.rng.random()<self.manifest['locale_policy']['norwegian_probability']:
   p=self.root/f'voices/nb/{character}/{event}_01.wav'
   if p.is_file():return p.relative_to(self.root).as_posix()
  candidates=sorted((self.root/f'voices/{lang}/{character}').glob(f'{event}_*.wav'))
  return self._pick((character,event,lang),[p.relative_to(self.root).as_posix() for p in candidates])
 def sfx(self,category,event):
  items=sorted((self.root/f'sfx/{category}').glob(f'{event}_*.wav'));return self._pick((category,event),[p.relative_to(self.root).as_posix() for p in items])
