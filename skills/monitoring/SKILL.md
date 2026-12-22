---
name: monitoring
description: Use to add or change monitoring in a .NET service - the Serilog and OpenTelemetry setup, a new meter or metric, a new ActivitySource or trace, or health checks. The ITIXO.Monitoring (LogInfra) conventions.
---

# Monitoring for .NET Services

The log rules for normal code (`ILogger<T>`, message templates, levels) are in `rules/lang-csharp.md` section 8.

## 1. Setup

1. Configure monitoring one time at startup, in one extension method on
   `IHostApplicationBuilder`. A second call duplicates the telemetry.
2. Bind the settings from the `Monitoring` configuration section: `ServiceName`,
   `OtlpEndpoint`, and `OtlpToken`. If `ServiceName` is empty, use the application
   name.
3. For logs, use Serilog with `AddSerilog`. Read the configuration, call
   `Enrich.FromLogContext()`, and write to the console.
4. Set the minimum log level to `Debug`. Override `System` and `Microsoft` to
   `Warning`.
5. For traces and metrics, call `AddOpenTelemetry()` and set the service name as the
   resource.
6. Add the ASP.NET Core and `HttpClient` instrumentation to traces and to metrics.
7. Add other instrumentation, for example the SQL client instrumentation, only in the
   service that needs it.
8. Export logs, traces, and metrics through OTLP over HTTP/protobuf, with a bearer
   token. Send logs with `Serilog.Sinks.OpenTelemetry`.
9. If `OtlpEndpoint` or `OtlpToken` is empty, do not register the OTLP exporters.
10. Keep `OtlpToken` in configuration or a secret store. Do not write it in code.
11. Do not add Application Insights, Prometheus, Jaeger, or Zipkin.
12. In an existing service with a different setup, keep that setup. Do not migrate it
    without a request of the user.

## 2. Metrics

1. Put the `Meter` and the instruments of a feature area in one `<Area>Telemetry`
   class, for example `SyncTelemetry`.
2. Name each meter `<ApplicationName>.<Area>`. The setup registers `<ApplicationName>`
   and `<ApplicationName>.*`. Register a meter with a different name with `AddMeter`.
3. Use `Counter<T>` for counts. Use `Histogram<T>` for durations and sizes.
4. Name instruments in lowercase dot notation, per the OpenTelemetry conventions, for
   example `sync.items.processed`.
5. Do not use a tag with many unique values, for example a user ID or a request ID.

## 3. Traces

1. Put the `ActivitySource` of a feature area in the same `<Area>Telemetry` class.
2. Name each source `<ApplicationName>.<Area>`. The setup registers `<ApplicationName>`
   and `<ApplicationName>.*`. Register a source with a different name with `AddSource`.
3. Start an activity for a business operation, a background job, or an outbound call
   that the automatic instrumentation does not cover.
4. Write `using var activity = <Area>Telemetry.Source.StartActivity("<Name>")`.
5. `StartActivity` can return `null`. Use `activity?.SetTag(...)`.
6. If the operation fails, call `activity?.SetStatus(ActivityStatusCode.Error)`.
7. Do not add custom correlation ID middleware. The W3C trace context of
   OpenTelemetry gives the correlation.

## 4. Health Checks

1. Map health checks to `/health` with `MapHealthChecks`.
2. Add a check for each database and for each required external dependency.
