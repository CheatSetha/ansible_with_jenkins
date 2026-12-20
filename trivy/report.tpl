{{- /* No scripts or inline styles: Jenkins blocks them in published reports. */ -}}
{{- $levels := list "CRITICAL" "HIGH" "MEDIUM" "LOW" "UNKNOWN" -}}
{{- $count := dict "CRITICAL" 0 "HIGH" 0 "MEDIUM" 0 "LOW" 0 "UNKNOWN" 0 -}}
{{- $total := 0 -}}
{{- $fixable := 0 -}}
{{- $results := . -}}
{{- range . -}}
  {{- range .Vulnerabilities -}}
    {{- $s := toString .Severity -}}
    {{- $_ := set $count $s (add (get $count $s) 1) -}}
    {{- $total = add $total 1 -}}
    {{- if .FixedVersion -}}{{- $fixable = add $fixable 1 -}}{{- end -}}
  {{- end -}}
{{- end -}}
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Trivy Image Scan</title>
<link rel="stylesheet" href="report.css">
</head>
<body>
<header>
<h1>Trivy Image Scan</h1>
<p class="muted">@IMAGE@, scanned on {{ now | date "2 Jan 2006, 15:04 MST" }}</p>
</header>
{{- if eq (int $total) 0 }}
<p class="clean">No known vulnerabilities found.</p>
{{- else }}
<section class="summary">
<p class="lead"><strong>{{ $total }}</strong> vulnerabilities <span class="muted">{{ $fixable }} can be fixed by updating</span></p>
<svg class="bar" viewBox="0 0 {{ $total }} 1" preserveAspectRatio="none" aria-hidden="true">
{{- $x := 0 }}
{{- range $levels }}
<rect class="{{ lower . }}" x="{{ $x }}" y="0" width="{{ get $count . }}" height="1"/>
{{- $x = add $x (get $count .) }}
{{- end }}
</svg>
<ul class="counts">
{{- range $levels }}
{{- if gt (int (get $count .)) 0 }}
<li class="{{ lower . }}"><a href="#{{ lower . }}"><b>{{ get $count . }}</b> {{ title (lower .) }}</a></li>
{{- end }}
{{- end }}
</ul>
</section>
{{- range $level := $levels }}
{{- if gt (int (get $count $level)) 0 }}
<details id="{{ lower $level }}" class="{{ lower $level }}"{{ if or (eq $level "CRITICAL") (eq $level "HIGH") }} open{{ end }}>
<summary>{{ title (lower $level) }} <span class="muted">{{ get $count $level }}</span></summary>
<table>
<thead><tr><th>Package</th><th>Vulnerability</th><th>Installed</th><th>Fixed in</th></tr></thead>
<tbody>
{{- range $r := $results }}
{{- range $r.Vulnerabilities }}
{{- if eq (toString .Severity) $level }}
<tr>
<td class="pkg">{{ escapeXML .PkgName }}{{ if gt (len $results) 1 }}<small>{{ escapeXML (toString $r.Type) }}</small>{{ end }}</td>
<td>{{ escapeXML (default "No description" .Title) }}<small><a href="{{ escapeXML .PrimaryURL }}">{{ escapeXML .VulnerabilityID }}</a></small></td>
<td class="ver" data-label="Installed">{{ escapeXML .InstalledVersion }}</td>
<td class="ver" data-label="Fixed in">{{ if .FixedVersion }}<span class="fix">{{ escapeXML .FixedVersion }}</span>{{ else }}<span class="muted">No fix yet</span>{{ end }}</td>
</tr>
{{- end }}
{{- end }}
{{- end }}
</tbody>
</table>
</details>
{{- end }}
{{- end }}
{{- end }}
</body>
</html>
