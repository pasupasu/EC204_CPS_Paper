from pathlib import Path
import pandas as pd
import numpy as np
p=Path(__file__).resolve().parent
d=pd.read_stata(p.parents[1]/'data/sl_quantitative_clean.dta',convert_categoricals=False)
d.loc[(d.marst==1)&(d.sploc==0),'spouse_esi']=np.nan
assert len(d)==109417 and d.spouse_esi.count()==109416 and (d.health==5).sum()==634
assert (d.jobchange==(d.numemps>=2)).all()
d['age_squared']=d.age.astype(float)**2
d['covid_period']=1*(d.year>=2021)
v='jobchange medspend_k_cap medspend_k_cap_sq age age_squared famsize covid_period'.split()
defs=[
'1 if the worker reported two or more employers in the prior calendar year, 0 if one. The reason for leaving is unobserved.',
r'Family out-of-pocket medical spending less premiums, in thousands of 1999 dollars. Values above the 99th percentile are capped at \$'+f'{1000*d.medspend_k_cap.max():,.0f}.',
'Square of capped spending in thousands of dollars.',
'Age in years at interview.','Age in years squared.','Number of family members.',
'1 for employment years 2020--2025, 0 for 2018--2019.']
rows=list(zip(v,defs))
r=d.race.map({100:1,200:2,651:3}).fillna(4)
z=d.educ
q=pd.Series(np.select([z.between(2,72),z==73,z.between(80,110),z==111,z.between(123,125)],range(1,6)))
assert q.min()==1
for name,x,names,base,desc in [
('race_group',r,'black asian other_race',1,'White is the reference group. Indicators identify Black, Asian, and other race categories, respectively.'),
('education_group',q,'high_school some_college bachelor graduate',1,"Highest attainment. Below high school is the reference. Categories are high school or GED, some college or an associate degree, bachelor's degree, and graduate or professional degree."),
('health',d.health,'very_good_health good_health fair_health poor_health',1,'Self-reported health. Excellent is the reference. Indicators identify very good, good, fair, and poor health.'),
('spouse_esi',d.spouse_esi,'spouse_no_plan spouse_owns_plan',0,'0 = no married spouse present (reference). 1 = spouse present without an employer plan in their own name. 2 = spouse present with such a plan. One unmatched record is missing.')]:
    names=names.split()
    rows.append((name+' / '+', '.join(names),desc))
    for i,n in enumerate(names,base+1):
        d[n]=(x==i).astype(float).where(x.notna())
        v.append(n)
rows += [('spend_x_spouse_no_plan, spend_x_spouse_owns_plan','Model 5 multiplies capped spending by each spouse indicator.'),(', '.join('medspend_k_cap_health_'+n for n in ['very_good','good','fair','poor']),'Model 6 multiplies capped spending by each health indicator.')]
def esc(n):return n.replace('_',r'\_')
out=[r'\begingroup\normalfont\fontsize{10.5pt}{12pt}\selectfont\setlength{\parindent}{0pt}\renewcommand{\arraystretch}{1.13}',r'\noindent\textbf{Table 1: Variable Definitions}\par\smallskip',r'\noindent\begin{tabular}{|p{.39\linewidth}|p{\dimexpr.61\linewidth-4\tabcolsep-3\arrayrulewidth\relax}|}\hline Variable & Definition and coding\\\hline']
for n,b in rows:
    out.append(r'\raggedright '+esc(n).replace(' / ',r'\newline ')+ ' & '+b+r'\\\hline')
out += [r'\end{tabular}\par\smallskip Indicators equal 1 for the named category and 0 otherwise. Source: IPUMS CPS ASEC, 2019--2026.\clearpage']
for k,title in [(2,'Summary Statistics of the Variables'),(3,'Summary Statistics by Number of Employers')]:
    out += [r'\noindent\textbf{Table '+str(k)+': '+title+r'}\par\smallskip',r'\renewcommand{\arraystretch}{1.23}\noindent\begin{tabular*}{\linewidth}{@{\extracolsep{\fill}}lrrrrr@{}}\hline & (1)&(2)&(3)&(4)&(5)\\']
    if k==3:out.append(r'&\multicolumn{2}{c}{One employer (0)}&\multicolumn{2}{c}{Two or more (1)}&\\')
    out.append('VARIABLES & '+('N & Mean & SD & Min & Max' if k==2 else 'N & Mean & N & Mean & Diff. (0$-$1)')+r'\\\hline\noalign{\vskip 4pt}')
    for n in v[k-2:]:
        x=d[n].dropna().astype(float)
        fmt=lambda y: f'{y:,.4f}' if n!='age_squared' else f'{y:,.2f}'
        if k==2: a=[f'{len(x):,}',fmt(x.mean()),fmt(x.std()),f'{x.min():g}',f'{x.max():g}']
        else:
            u,h=[x[d.jobchange==j] for j in (0,1)]
            a=[f'{len(u):,}',fmt(u.mean()),f'{len(h):,}',fmt(h.mean()),fmt(u.mean()-h.mean())]
        out.append(' & '.join([esc(n)]+a)+r'\\')
    out.extend([r'\hline\end{tabular*}\par\smallskip Unweighted statistics. Indicator means are proportions. Spending is in thousands of 1999 dollars. One missing spouse link affects only the spouse indicators. '+('SD is the sample standard deviation.' if k==2 else 'Differences use unrounded group means.'),r'\clearpage'])
(p/'tables1-3.tex').write_text('\n'.join(out+[r'\endgroup','']))
