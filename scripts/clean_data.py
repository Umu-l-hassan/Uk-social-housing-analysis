import re, glob, sys
import numpy as np, pandas as pd
from python_calamine import CalamineWorkbook
RAW, OUT = sys.argv[1], sys.argv[2]
LA = re.compile(r'^E0[6789]\d{6}$')

def sheet(f, name): return CalamineWorkbook.from_path(f).get_sheet_by_name(name).to_python()
def num(x):
    if isinstance(x,(int,float)): return float(x)
    try: return float(str(x).replace(',','').strip())
    except: return np.nan

# ---------- lookup + dimension from Live Table 600 ----------
rows = sheet(f'{RAW}/waiting_list/Live_Table_600.ods','Local_Authority_Data')
hdr = rows[3]; body = [r for r in rows[4:] if LA.match(str(r[0]))]
lt600 = pd.DataFrame(body, columns=hdr)
code_map = dict(zip(lt600['Local authority code'], lt600['LAD25CD']))
code_map.update({'E08000016':'E08000038','E08000019':'E08000039'})  # Barnsley, Sheffield 2023 recode
dim = (lt600[['LAD25CD','LAD25NM','Region code','Region name']].drop_duplicates('LAD25CD')
       .rename(columns={'LAD25CD':'la_code','LAD25NM':'la_name','Region code':'region_code','Region name':'region_name'})
       .sort_values('la_code'))
dim['la_type'] = dim.la_code.str[:3].map({'E06':'Unitary authority','E07':'Shire district','E08':'Metropolitan district','E09':'London borough'})
dim.to_csv(f'{OUT}/dim_local_authority.csv', index=False)
valid = set(dim.la_code)

def to_lad25(df, vals):
    """Map old codes to 2025 LAs and sum predecessors; blank only if all are blank."""
    df = df.copy(); df['la_code'] = df['code'].map(code_map).fillna(df['code'])
    df = df[df.la_code.isin(valid)]
    g = df.groupby(['la_code','year'])[vals]
    return g.sum(min_count=1).reset_index()

def as_int(df):
    """Write counts as whole numbers (blank stays blank) so SQL INT columns load cleanly."""
    for c in df.select_dtypes('number').columns:
        if not any(k in c for k in ('pct','per_')): df[c] = df[c].round().astype('Int64')
    return df

def finish(df, name, cols):
    df = df.merge(dim[['la_code','la_name','region_name']], on='la_code', how='left')
    df = df[['la_code','la_name','region_name','year'] + cols].sort_values(['la_code','year'])
    df = as_int(df)
    df.to_csv(f'{OUT}/{name}.csv', index=False); print(name, df.shape, df.year.min(), df.year.max())
    return df

# ---------- waiting list ----------
yrs = [str(y) for y in range(2019, 2027)]
wl = lt600.melt(id_vars=['Local authority code'], value_vars=yrs, var_name='year', value_name='households_on_waiting_list')
wl = wl.rename(columns={'Local authority code':'code'}); wl['year']=wl.year.astype(int)
wl['households_on_waiting_list']=wl.households_on_waiting_list.map(num)
wl = finish(to_lad25(wl, ['households_on_waiting_list']), 'fact_waiting_list', ['households_on_waiting_list'])

# ---------- social housing stock (Live Table 100) ----------
recs=[]
for y in range(2019, 2026):
    rows = sheet(f'{RAW}/stock/LiveTable100.ods', str(y))
    hi = next(i for i,r in enumerate(rows) if any('Private' in str(c) for c in r) and any('Local' in str(c) for c in r))
    h = [str(c).lower() for c in rows[hi]]
    ci = {k: next(i for i,c in enumerate(h) if p(c)) for k,p in {
        'la':lambda c: c.startswith('local authority'), 'prp':lambda c: c.startswith('private registered'),
        'ops':lambda c: c.startswith('other public'), 'total':lambda c: c.startswith('total')}.items()}
    for r in rows[hi+1:]:
        code = next((str(c) for c in r[:3] if LA.match(str(c))), None)
        if code: recs.append(dict(code=code, year=y, la_owned_stock=num(r[ci['la']]), prp_stock=num(r[ci['prp']]), total_dwellings=num(r[ci['total']])))
st = pd.DataFrame(recs)
st = to_lad25(st, ['la_owned_stock','prp_stock','total_dwellings'])
st['social_stock_total'] = st.la_owned_stock + st.prp_stock
st['social_stock_pct'] = (100*st.social_stock_total/st.total_dwellings).round(2)
st = finish(st, 'fact_social_stock', ['la_owned_stock','prp_stock','social_stock_total','total_dwellings','social_stock_pct'])

# ---------- affordable housing supply (AHS open data, completions) ----------
a = pd.read_csv(f'{RAW}/affordable_supply/AHS_199192_to_202526_open_data.csv', low_memory=False)
a = a[(a.Completions=='Completion')]
a['year'] = a.Year.str[:4].astype(int)+1
a = a[a.year.between(2020, 2026)]
grp = {'Social Rent':'social_rent','Affordable Rent':'affordable_rent','London Affordable Rent':'affordable_rent',
       'Intermediate Rent':'intermediate_rent','Shared Ownership':'affordable_ownership','Affordable Home Ownership':'affordable_ownership',
       'First Homes':'affordable_ownership','Unknown':'unknown_tenure'}
a['t'] = a.Tenure.map(grp).fillna('unknown_tenure')
p = a.pivot_table(index=['LAD25CD','year'], columns='t', values='Units', aggfunc='sum', fill_value=0).reset_index()
p = p.rename(columns={'LAD25CD':'la_code'})
tc = ['social_rent','affordable_rent','intermediate_rent','affordable_ownership','unknown_tenure']
for c in tc:
    if c not in p: p[c]=0
p = p.rename(columns={c: c+'_completions' for c in tc})
p['affordable_completions_total'] = p[[c+'_completions' for c in tc]].sum(axis=1)
p['social_and_affordable_rent_completions'] = p.social_rent_completions + p.affordable_rent_completions
# every LA x year, zero where nothing delivered
full = pd.MultiIndex.from_product([sorted(valid), range(2020,2027)], names=['la_code','year']).to_frame(index=False)
p = full.merge(p, on=['la_code','year'], how='left').fillna(0)
p['financial_year'] = (p.year-1).astype(str)+'-'+(p.year%100).astype(str).str.zfill(2)
cols = ['financial_year','affordable_completions_total','social_and_affordable_rent_completions']+[c+'_completions' for c in tc]
p = finish(p, 'fact_affordable_supply', cols)

# ---------- population (ONS MYE4, 2023 boundaries) ----------
rows = sheet(f'{RAW}/population/mye25tablesew.xlsx','MYE4')
hi = next(i for i,r in enumerate(rows) if r[0]=='Code')
pop = pd.DataFrame([r for r in rows[hi+1:] if LA.match(str(r[0]))], columns=rows[hi])
pop = pop.melt(id_vars=['Code'], value_vars=[c for c in rows[hi] if str(c).startswith('Mid-')], var_name='year', value_name='population')
pop['year']=pop.year.str[4:].astype(int); pop=pop[pop.year>=2019]; pop['population']=pop.population.map(num)
pop = pop.rename(columns={'Code':'code'})
pop = finish(to_lad25(pop, ['population']), 'fact_population', ['population'])

# ---------- homelessness: assessments (annual) + temporary accommodation (31 March) ----------
recs=[]
for f in glob.glob(f'{RAW}/homelessness/*'):
    m = re.search(r'(20\d\d)-?(20)?(\d\d)', f.split('/')[-1]); y = int(m.group(1))+1
    wb = CalamineWorkbook.from_path(f); s = [n for n in wb.sheet_names if n.startswith('A1')][0]
    for r in wb.get_sheet_by_name(s).to_python():
        if LA.match(str(r[0]).strip()):
            recs.append(dict(code=str(r[0]).strip(), year=y, households_assessed=num(r[4]), households_owed_duty=num(r[6])))
h = to_lad25(pd.DataFrame(recs), ['households_assessed','households_owed_duty'])
recs=[]
for f in glob.glob(f'{RAW}/homelessness_ta/*'):
    y = int(re.search(r'(20\d\d)03', f).group(1))
    wb = CalamineWorkbook.from_path(f); s = [n for n in wb.sheet_names if n.startswith('TA1')][0]
    rows = wb.get_sheet_by_name(s).to_python()
    col = 2 if any('Households in TA' in str(c) for r in rows[:8] for c in r[:3]) else 4
    for r in rows:
        if LA.match(str(r[0]).strip()):
            recs.append(dict(code=str(r[0]).strip(), year=y, households_in_temporary_accommodation=num(r[col])))
ta = to_lad25(pd.DataFrame(recs), ['households_in_temporary_accommodation'])
h = h.merge(ta, on=['la_code','year'], how='outer')
h['financial_year'] = (h.year-1).astype(str)+'-'+(h.year%100).astype(str).str.zfill(2)
h = finish(h, 'fact_homelessness', ['financial_year','households_assessed','households_owed_duty','households_in_temporary_accommodation'])

# ---------- combined table for Power BI ----------
m = wl.merge(st.drop(columns=['la_name','region_name']), on=['la_code','year'], how='outer')
for d in (p, pop, h): m = m.merge(d.drop(columns=['la_name','region_name','financial_year'], errors='ignore'), on=['la_code','year'], how='outer')
m = m.drop(columns=['la_name','region_name']).merge(dim[['la_code','la_name','region_name']], on='la_code')
m = m[m.year.between(2020,2025)]
m['waiting_list_per_1000_pop'] = (1000*m.households_on_waiting_list/m.population).round(2)
m['ta_per_1000_pop'] = (1000*m.households_in_temporary_accommodation/m.population).round(2)
m['rent_completions_per_100_waiting'] = (100*m.social_and_affordable_rent_completions/m.households_on_waiting_list.replace(0,np.nan)).round(2)
m['waiting_list_minus_rent_completions'] = m.households_on_waiting_list - m.social_and_affordable_rent_completions
first = ['la_code','la_name','region_name','year']
m = m[first+[c for c in m.columns if c not in first]].sort_values(['la_code','year'])
m = as_int(m)
m.to_csv(f'{OUT}/housing_pressure_combined.csv', index=False); print('combined', m.shape)
