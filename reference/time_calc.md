# Times relative to an event (typically dosing)

Times relative to an event (typically dosing)

## Usage

``` r
time_calc(time_event, time_obs, units = NULL)
```

## Arguments

- time_event:

  A vector of times for events

- time_obs:

  A vector of times for observations

- units:

  Time unit for `POSIXt` and `difftime` inputs: one of `"secs"`,
  `"mins"`, `"hours"`, `"days"`, `"weeks"`, or their abbreviations
  `"sec"`, `"min"`, `"hr"`, `"day"`, `"week"` (`"auto"` is not allowed).
  Defaults to `NULL` (for numeric inputs).

## Value

A data.frame with columns for:

- event_number_before:

  The index of `time_event` that is the last one at or before `time_obs`
  (`time_event <= time_obs`), or `NA` if none. For duplicated events
  equal to `time_obs`, this is the last matching index.

- event_number_after:

  The index of `time_event` that is the first one at or after `time_obs`
  (`time_event >= time_obs`), or `NA` if none. For duplicated events
  equal to `time_obs`, this is the first matching index.

- time_after_event:

  The time `time_obs` is after the event at `event_number_before`
  (`time_obs - time_event[event_number_before]`, non-negative; `0` when
  `time_obs == time_event`, or `NA` if no event is at or before
  `time_obs`).

- time_before_event:

  The time `time_obs` is before the event at `event_number_after`
  (`time_obs - time_event[event_number_after]`, non-positive, i.e.,
  negative before the event; `0` when `time_obs == time_event`, or `NA`
  if no event is at or after `time_obs`).

- time_after_first:

  The time after the first event (negative, zero, or positive; `NA` if
  no non-missing events are provided).

When `time_obs` equals an event time, both `time_after_event` and
`time_before_event` are `0`; otherwise, they are calculated relative to
the event index in `event_number_before` and `event_number_after`,
respectively.
