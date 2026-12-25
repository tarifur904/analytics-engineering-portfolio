{{ config(severity = 'warn') }}
-- Early warning (doesn't fail the build): if more than 5% of a raw table can't be
-- used, something probably changed upstream, like a new date format.
select
    raw_table,
    sum(share) as flagged_share
from {{ ref('data_quality') }}
where outcome not in ('ok - used', 'duplicate', 'older_copy')
group by raw_table
having sum(share) > 0.05
