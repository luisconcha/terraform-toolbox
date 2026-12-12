-- catálogo das séries temporais
create table public.series (
    series_code INTEGER not null,
    series_key VARCHAR(50) not null,
    series_name VARCHAR(150) not null,
    description TEXT not null,
    unit VARCHAR(30) not null,
    frequency VARCHAR(20) not null,
    calendar_type VARCHAR(30) not null,
    source_url TEXT not null,

    constraint pk_series primary key (series_code),

    constraint uq_series_series_key unique (series_key),

    constraint ck_series_code check (series_code > 0),

    constraint ck_series_frequency
        check (frequency in ('daily', 'monthly', 'annual')),

    constraint ck_series_calendar_type
        check (calendar_type in (
            'calendar_days',
            'fx_calendar',
            'month_start',
            'year_start'
        ))
);
-- dimensão calendário
create table public.calendar (
    calendar_date DATE not null,
    year smallint not null,
    semester smallint not null,
    quarter smallint not null,
    month smallint not null,
    month_name VARCHAR(15) not null,
    month_name_short VARCHAR(3) not null,
    year_month VARCHAR(7) not null,
    day_of_month smallint not null,
    day_of_year smallint not null,
    iso_week smallint not null,
    iso_year smallint not null,
    day_of_week smallint not null,
    day_name VARCHAR(20) not null,
    day_name_short VARCHAR(3) not null,
    is_weekend BOOLEAN not null,
    is_month_start BOOLEAN not null,
    is_month_end BOOLEAN not null,
    is_leap_year BOOLEAN not null,

    constraint pk_dim_calendar primary key (calendar_date),

    constraint ck_dim_calendar_semester
        check (semester between 1 and 2),

    constraint ck_dim_calendar_quarter
        check (quarter between 1 and 4),

    constraint ck_dim_calendar_month
        check (month between 1 and 12),

    constraint ck_dim_calendar_day_of_month
        check (day_of_month between 1 and 31),

    constraint ck_dim_calendar_day_of_year
        check (day_of_year between 1 and 366),

    constraint ck_dim_calendar_iso_week
        check (iso_week between 1 and 53),

    constraint ck_dim_calendar_day_of_week
        check (day_of_week between 1 and 7)
);
-- observações econômicas normalizadas e vigentes
create table public.observations (
    series_code INTEGER not null,
    reference_date DATE not null,
    value numeric not null,
    ingested_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,

    constraint pk_observations
        primary key (series_code,reference_date),

    constraint fk_observations_series
        foreign key (series_code)
        references public.series (series_code)
        on
delete
	restrict,
	constraint fk_observations_calendar
        foreign key (reference_date)
        references public.calendar (calendar_date)
        on
	delete
		restrict,
		constraint ck_observations_value_finite
        check (
            value not in (
                'NaN'::numeric,
		'Infinity'::numeric,
		'-Infinity'::numeric
            )
        ),
		constraint ck_observations_updated_at
        check (updated_at >= ingested_at)
);
