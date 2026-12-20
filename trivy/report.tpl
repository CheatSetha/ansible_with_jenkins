{{- $levels := list "CRITICAL" "HIGH" "MEDIUM" "LOW" "UNKNOWN" -}}
{{- $count := dict "CRITICAL" 0 "HIGH" 0 "MEDIUM" 0 "LOW" 0 "UNKNOWN" 0 -}}
{{- $total := 0 -}}
{{- $fixable := 0 -}}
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
<title>Dependency Check</title>
<link rel="stylesheet" href="report.css">
</head>
<body>
<h1>Dependency Check</h1>
<p class="sub">Scanned by Trivy on {{ now | date "2006-01-02 15:04 MST" }}</p>
<div class="cards">
{{- range $levels }}
<div class="card {{ lower . }}"><b>{{ get $count . }}</b><span>{{ . }}</span></div>
{{- end }}
</div>
<p><strong>{{ $total }}</strong> vulnerabilities found, <strong>{{ $fixable }}</strong> with a fix available.</p>
{{- $results := . }}
{{- if eq (int $total) 0 }}
<p class="ok">No known vulnerabilities.</p>
{{- else }}
<table>
<thead><tr><th>Severity</th><th>Package</th><th>Installed</th><th>Fixed in</th><th>Vulnerability</th><th>File</th></tr></thead>
<tbody>
{{- range $level := $levels }}
{{- range $r := $results }}
{{- range $r.Vulnerabilities }}
{{- if eq (toString .Severity) $level }}
<tr>
<td><span class="tag {{ lower $level }}">{{ $level }}</span></td>
<td>{{ escapeXML .PkgName }}</td>
<td>{{ escapeXML .InstalledVersion }}</td>
<td>{{ if .FixedVersion }}{{ escapeXML .FixedVersion }}{{ else }}No fix yet{{ end }}</td>
<td><a href="{{ escapeXML .PrimaryURL }}">{{ escapeXML .VulnerabilityID }}</a><br>{{ escapeXML .Title }}</td>
<td>{{ escapeXML $r.Target }}</td>
</tr>
{{- end }}
{{- end }}
{{- end }}
{{- end }}
</tbody>
</table>
{{- end }}
</body>
</html>
