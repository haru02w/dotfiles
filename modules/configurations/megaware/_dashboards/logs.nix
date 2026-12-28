# Search and watch the journal (VictoriaLogs). For live tailing and ad-hoc LogsQL,
# use Explore with the VictoriaLogs datasource.
{ d, ... }:
let
  # The plugin expands `field:$var` to field:in("a", "b"), and "All" to in(*).
  filter = "_SYSTEMD_UNIT:$unit $level $search";
in
d.dashboard {
  uid = "logs";
  title = "Logs";
  from = "now-1h";
  refresh = "10s";
  variables = [
    {
      name = "unit";
      label = "Service";
      type = "query";
      datasource = d.vl;
      query = {
        type = "fieldValue";
        field = "_SYSTEMD_UNIT";
        query = "*";
        limit = 500;
      };
      refresh = 2;
      multi = true;
      includeAll = true;
      current = {
        text = [ "All" ];
        value = [ "$__all" ];
      };
    }
    {
      name = "level";
      label = "Level";
      type = "custom";
      query = "All : *,Errors : (PRIORITY:in(\"0\"\\, \"1\"\\, \"2\"\\, \"3\") OR ERROR OR FATAL),Warnings and errors : (PRIORITY:in(\"0\"\\, \"1\"\\, \"2\"\\, \"3\"\\, \"4\") OR ERROR OR FATAL OR WARN OR WARNING)";
      current = {
        text = "All";
        value = "*";
      };
    }
    {
      name = "search";
      label = "Search (LogsQL)";
      type = "textbox";
      query = "";
    }
  ];
  panels = [
    (d.panel {
      type = "timeseries";
      title = "Log lines per service";
      pos = [ 0 0 24 7 ];
      datasource = d.vl;
      queries = [
        {
          expr = "${filter} | stats by (_SYSTEMD_UNIT) count() lines";
          queryType = "statsRange";
          legendFormat = "{{_SYSTEMD_UNIT}}";
        }
      ];
      defaults.custom = {
        drawStyle = "bars";
        stacking.mode = "normal";
        fillOpacity = 80;
      };
    })
    (d.logs {
      title = "Logs";
      pos = [ 0 7 24 22 ];
      expr = filter;
    })
  ];
}
