# mpq

A command-line tool to execute MixPanel Query API requests. Designed for both human users and AI agents.

## Installation

```
gem install mpq
```

## Configuration

Create `~/.mpq.yml`:

```yaml
username: your-service-account-username
secret: your-service-account-secret
project_id: "123456"
region: us  # us, eu, or in
```

Or use environment variables:

```
MIXPANEL_USERNAME=your-service-account-username
MIXPANEL_SECRET=your-service-account-secret
MIXPANEL_PROJECT_ID=123456
MIXPANEL_REGION=us
```

## Usage

### Segmentation

```
mpq segmentation --event "Signed Up" --from 7d --to today
mpq segmentation --event "Page View" --from 2026-03-01 --to 2026-03-09 --on "properties.$browser" --unit day
mpq segmentation --event "Purchase" --from 1m --to today --type unique --format tsv
```

### Funnels

```
mpq funnels --funnel-id 12345 --from 7d --to today
mpq funnels --funnel-id 12345 --from 2026-03-01 --to 2026-03-09 --on "properties.$os"
```

### Retention

```
mpq retention --from 30d --to today
mpq retention --from 2026-02-01 --to 2026-03-09 --born-event "Signed Up" --event "Login"
```

### Insights

```
mpq insights --bookmark-id 67890
```

### Cohorts

```
mpq cohorts
mpq cohorts --format table
```

### Engage (User Profiles)

```
mpq engage
mpq engage --where 'properties["$email"] == "test@example.com"'
mpq engage --distinct-id "user123"
```

### Date Formats

- `yyyy-mm-dd` (e.g., `2026-03-01`)
- `today`, `yesterday`
- `Nd` - N days ago (e.g., `7d`)
- `Nw` - N weeks ago (e.g., `2w`)
- `Nm` - N months ago (e.g., `1m`)

### Output Formats

- `--format json` (default) - JSON output
- `--format tsv` - Tab-separated values
- `--format table` - ASCII table
- `--raw` - Raw JSON without pretty-printing

### Global Options

- `--region` - MixPanel region (`us`, `eu`, `in`)
- `--project-id` - MixPanel project ID

## License

MIT License. See [LICENSE.txt](LICENSE.txt) for details.
