import json

with open('lib/l10n/app_en.arb', encoding='utf-8') as f:
    en = json.load(f)

with open('lib/l10n/app_fil.arb', encoding='utf-8') as f:
    fil = json.load(f)

en_keys = [k for k in en.keys() if not k.startswith('@')]
fil_keys = [k for k in fil.keys() if not k.startswith('@')]

missing = [k for k in en_keys if k not in fil_keys]
print('Missing keys in app_fil.arb:')
for k in missing:
    val = en[k]
    if isinstance(val, str):
        print(f'  {k}: {repr(val)}')
    else:
        print(f'  {k}: (non-string)')

print(f'\nTotal missing: {len(missing)}')
print(f'EN keys: {len(en_keys)}, FIL keys: {len(fil_keys)}')
