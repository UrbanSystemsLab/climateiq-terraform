# H3 tileserver

tileserver-gl on GKE, serving the PMTiles that `h3-pipeline-job` releases to a tiles bucket.

| Overlay | Cluster (project `climateiq`) | Bucket | Host | Global static IP |
|---|---|---|---|---|
| `test` | `climateiq-dev-cluster` | `climateiq-h3-tiles` | `tilesdev.climateiq.org` | `h3-tileserver-dev-static-ip` |

## Releases

`base/start.sh` checks `tileserver/releases/current` in the bucket every minute, and reloads
tileserver-gl when it names another release. Publishing needs no change here. To roll back, write an
older release's name to `releases/current`.
