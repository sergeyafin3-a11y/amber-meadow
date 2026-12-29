import sys; from wear2 import *
for sx in('girl','boy'):
    for k,f in WEAR2.items():
        try: P=f(sx).P; print(sx,k,count(P),sorted(set(P['mat'])))
        except Exception as e:
            import traceback; t=traceback.extract_tb(e.__traceback__); print(sx,k,'ОШИБКА',repr(e)[:200],[(q.lineno,q.name) for q in t][-4:])
