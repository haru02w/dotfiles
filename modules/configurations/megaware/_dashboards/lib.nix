# Helpers for the Grafana dashboards written in Nix (grafana.nix builds them).
# The "_" directory keeps import-tree from loading these files as modules.
{ lib }:
rec {
  vm = {
    type = "prometheus";
    uid = "victoriametrics";
  };
  vl = {
    type = "victoriametrics-logs-datasource";
    uid = "victorialogs";
  };

  # A query: q "expr" "legend", optionally // { instant = true; }.
  q = expr: legendFormat: { inherit expr legendFormat; };

  # pos = [ x y w h ] on Grafana's 24-column grid.
  panel =
    {
      type,
      title,
      pos,
      unit ? "none",
      queries ? [ ],
      datasource ? vm,
      defaults ? { },
      overrides ? [ ],
      options ? { },
      description ? "",
    }:
    {
      inherit
        type
        title
        datasource
        options
        description
        ;
      gridPos = lib.listToAttrs (lib.zipListsWith lib.nameValuePair [ "x" "y" "w" "h" ] pos);
      targets = lib.imap0 (
        i: t:
        {
          inherit datasource;
          refId = lib.elemAt (lib.stringToCharacters "ABCDEFGHIJKLMNOP") i;
        }
        // t
      ) queries;
      fieldConfig = {
        defaults = {
          inherit unit;
        }
        // defaults;
        inherit overrides;
      };
    };

  stat = args: panel ({ type = "stat"; } // args);
  timeseries = args: panel ({ type = "timeseries"; } // args);

  # Threshold steps from [ color value ] pairs; the first value is the base (null).
  steps = pairs: {
    mode = "absolute";
    steps = map (p: {
      color = lib.elemAt p 0;
      value = lib.elemAt p 1;
    }) pairs;
  };
  # 0 green, from `from` up red: counts of things that should be zero.
  zeroIsGood = from: {
    defaults.thresholds = steps [
      [
        "green"
        null
      ]
      [
        "red"
        from
      ]
    ];
    options.colorMode = "background";
  };
  # 1 = up (green), 0 = down (red).
  upDown = up: down: {
    defaults = {
      color.mode = "thresholds";
      thresholds = steps [
        [
          "red"
          null
        ]
        [
          "green"
          1
        ]
      ];
      mappings = [
        {
          type = "value";
          options = {
            "0".text = down;
            "1".text = up;
          };
        }
      ];
    };
    options.colorMode = "background";
  };

  logs =
    {
      title,
      pos,
      expr,
    }:
    panel {
      type = "logs";
      inherit title pos;
      datasource = vl;
      queries = [
        {
          inherit expr;
          queryType = "instant";
        }
      ];
      options = {
        sortOrder = "Descending";
        wrapLogMessage = true;
        showTime = true;
        enableLogDetails = true;
      };
    };

  dashboard =
    {
      uid,
      title,
      panels,
      variables ? [ ],
      from ? "now-24h",
      refresh ? "1m",
    }:
    {
      inherit uid title panels refresh;
      timezone = "browser";
      schemaVersion = 39;
      editable = false;
      templating.list = variables;
      time = {
        inherit from;
        to = "now";
      };
    };

  unitActive = unit: ''max(node_systemd_unit_state{name="${unit}.service", state="active"})'';
  # Journal lines that are errors: syslog priority 0-3, or an error level in the text
  # (most services log everything at priority 6). Login sessions are noise.
  errorLogs = ''(PRIORITY:in("0", "1", "2", "3") OR ERROR OR FATAL) -_SYSTEMD_UNIT:~"^(session-|user@)"'';
}
