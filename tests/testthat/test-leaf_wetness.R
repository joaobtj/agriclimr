test_that("estimate_lwd_rh basic threshold logic works", {
  hourly_rh <- c(80, 85, 90, 91, 84)
  expect_equal(estimate_lwd_rh(hourly_rh, threshold = 85), c(0, 1, 1, 1, 0))
})

test_that("daily_to_hourly_lwd returns daily consolidated output by default", {
  daily_series <- tibble::tibble(
    date = as.Date("2026-06-01") + 0:4,
    lat = rep(-27.3, 5),
    tmin = c(12.0, 13.5, 11.0, 10.5, 14.0),
    tmax = c(22.0, 24.5, 21.0, 19.5, 23.0),
    rh_mean = c(80, 75, 85, 90, 70)
  )

  result <- daily_to_hourly_lwd(daily_series, date, tmin, tmax, rh_mean, lat, rh_threshold = 85)

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 5)
  expect_equal(colnames(result), c("date", "lwd_daily_sum"))
  expect_s3_class(result$date, "Date")
  expect_true(all(result$lwd_daily_sum >= 0 & result$lwd_daily_sum <= 24))
})

test_that("daily_to_hourly_lwd builds full hourly weather matrix when requested", {
  daily_series <- tibble::tibble(
    date = as.Date("2026-06-01") + 0:4,
    lat = rep(-27.3, 5),
    tmin = c(12.0, 13.5, 11.0, 10.5, 14.0),
    tmax = c(22.0, 24.5, 21.0, 19.5, 23.0),
    rh_mean = c(80, 75, 85, 90, 70)
  )

  result <- daily_to_hourly_lwd(
    daily_series, date, tmin, tmax, rh_mean, lat,
    rh_threshold = 85,
    output = "hourly"
  )

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 120) # 5 days * 24 hours

  expected_cols <- c("datetime", "temperature_hourly", "rh_hourly", "leaf_wetness_hourly", "lwd_daily_sum")
  expect_equal(colnames(result), expected_cols)
  expect_s3_class(result$datetime, "POSIXct")

  expect_true(all(result$leaf_wetness_hourly %in% c(0, 1)))
  expect_true(all(result$lwd_daily_sum >= 0 & result$lwd_daily_sum <= 24))
})

test_that("daily and hourly outputs return identical daily LWD sums", {
  daily_series <- tibble::tibble(
    date = as.Date("2026-06-01") + 0:4,
    lat = rep(-27.3, 5),
    tmin = c(12.0, 13.5, 11.0, 10.5, 14.0),
    tmax = c(22.0, 24.5, 21.0, 19.5, 23.0),
    rh_mean = c(80, 75, 85, 90, 70)
  )

  res_daily <- daily_to_hourly_lwd(daily_series, date, tmin, tmax, rh_mean, lat, output = "daily")
  res_hourly <- daily_to_hourly_lwd(daily_series, date, tmin, tmax, rh_mean, lat, output = "hourly")

  hourly_sums <- res_hourly$lwd_daily_sum[seq(1, nrow(res_hourly), by = 24)]
  expect_equal(res_daily$lwd_daily_sum, hourly_sums)
})

test_that("daily_to_hourly_lwd safely handles NAs in both daily and hourly outputs", {
  bad_series <- tibble::tibble(
    date = as.Date("2026-06-01") + 0:4,
    lat = rep(-27.3, 5),
    tmin = c(12.0, NA, 11.0, 10.5, 14.0),
    tmax = c(22.0, 24.5, 21.0, 19.5, 23.0),
    rh_mean = c(80, 75, 85, 90, 70)
  )

  res_daily <- daily_to_hourly_lwd(bad_series, date, tmin, tmax, rh_mean, lat, output = "daily")
  expect_equal(nrow(res_daily), 5)
  expect_true(is.na(res_daily$lwd_daily_sum[2]))
  expect_false(any(is.na(res_daily$lwd_daily_sum[-2])))

  res_hourly <- daily_to_hourly_lwd(bad_series, date, tmin, tmax, rh_mean, lat, output = "hourly")
  expect_equal(nrow(res_hourly), 120)
  expect_true(all(is.na(res_hourly$leaf_wetness_hourly[25:48])))
  expect_true(all(is.na(res_hourly$lwd_daily_sum[25:48])))
})

test_that("daily_to_hourly_lwd rejects invalid output argument", {
  daily_series <- tibble::tibble(
    date = as.Date("2026-06-01"),
    lat = -27.3,
    tmin = 12.0,
    tmax = 22.0,
    rh_mean = 80
  )

  expect_error(
    daily_to_hourly_lwd(daily_series, date, tmin, tmax, rh_mean, lat, output = "weekly")
  )
})
