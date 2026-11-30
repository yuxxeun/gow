@get external fieldValue: {..} => string = "value"

let eventValue = event => event->ReactEvent.Form.target->fieldValue
let emptyItems: array<Url.item> = []
let browserOrigin: string = %raw("window.location.origin")

let ensureTrailingSlash = value =>
  value->String.endsWith("/") ? value : value ++ "/"

let shortUrlBase = items =>
  switch items->Array.get(0) {
  | Some(item) =>
    let url = item.Url.short_url
    let endIndex = url->String.length - item.Url.short_code->String.length
    url->String.slice(~start=0, ~end=endIndex)->ensureTrailingSlash
  | None => browserOrigin->ensureTrailingSlash
  }

module BrandMark = {
  @react.component
  let make = () =>
    <div className="flex items-center gap-3">
      <div
        className="flex h-9 w-9 items-center justify-center rounded-md bg-primary font-display text-sm font-semibold text-primary-foreground">
        {"P"->React.string}
      </div>
      <div>
        <p className="font-display text-sm font-semibold tracking-tight text-foreground">
          {"Pendekin"->React.string}
        </p>
        <p className="text-[11px] text-muted-foreground">{"URL shortener"->React.string}</p>
      </div>
    </div>
}

module CopyAction = {
  @react.component
  let make = (~item: Url.item, ~copied: bool, ~onCopy: (Url.item, string => unit) => unit) => {
    let hint = Joyco.useActionHint()
    let emit = hint.emit

    <Joyco.Button
      variant="outline"
      size="sm"
      title="Salin tautan pendek"
      className="h-8 rounded-md border-border bg-card px-3 text-xs font-medium text-foreground transition-colors hover:bg-muted"
      onClick={_ => onCopy(item, text => emit(text->React.string))}>
      {copied ? "Tersalin"->React.string : "Salin"->React.string}
    </Joyco.Button>
  }
}

@react.component
let make = () => {
  let (originalUrl, setOriginalUrl) = React.useState(() => "")
  let (shortCode, setShortCode) = React.useState(() => "")
  let (description, setDescription) = React.useState(() => "")
  let (items, setItems) = React.useState(() => emptyItems)
  let (error, setError) = React.useState(() => "")
  let (notice, setNotice) = React.useState(() => "")
  let (saving, setSaving) = React.useState(() => false)
  let (loading, setLoading) = React.useState(() => true)
  let (copiedCode, setCopiedCode) = React.useState(() => "")

  let slug = shortCode->String.trim
  let previewUrl = slug == "" ? "Kode otomatis akan dibuat" : shortUrlBase(items) ++ slug

  let loadUrls = async () => {
    setLoading(_ => true)
    switch await Url.list() {
    | Ok(response) => setItems(_ => response.data)
    | Error(message) => setError(_ => message)
    }
    setLoading(_ => false)
  }

  React.useEffect0(() => {
    let _ = loadUrls()
    None
  })

  let handleSubmit = async event => {
    ReactEvent.Form.preventDefault(event)
    setError(_ => "")
    setNotice(_ => "")
    setSaving(_ => true)

    switch await Url.create(~originalUrl, ~shortCode, ~description) {
    | Ok(response) =>
      setItems(previous => [response.data, ...previous])
      setOriginalUrl(_ => "")
      setShortCode(_ => "")
      setDescription(_ => "")
      setNotice(_ => "Tautan berhasil dibuat.")
    | Error(message) => setError(_ => message)
    }

    setSaving(_ => false)
  }

  let handleDelete = async item => {
    setError(_ => "")
    switch await Url.remove(item.Url.id) {
    | Ok(_) =>
      setItems(previous => previous->Array.filter(entry => entry.Url.id != item.Url.id))
      setNotice(_ => "Tautan berhasil dihapus.")
    | Error(message) => setError(_ => message)
    }
  }

  let handleCopy = async (item, notify) => {
    let copied = await Url.copy(item.Url.short_url)
    if copied {
      setCopiedCode(_ => item.Url.short_code)
      notify("Tautan disalin")
    } else {
      notify("Gagal menyalin tautan")
    }
  }

  <div className="min-h-screen bg-background text-foreground">
    <header className="border-b border-border bg-card">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-5 py-4 sm:px-8">
        <BrandMark />
        <Joyco.Cluster className="gap-3" align="center">
          <span
            className="inline-flex items-center gap-2 rounded-full bg-muted px-3 py-1 text-xs font-medium text-muted-foreground">
            <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
            {"API siap digunakan"->React.string}
          </span>
        </Joyco.Cluster>
      </div>
    </header>

    <section className="mx-auto max-w-6xl px-5 pb-10 pt-12 sm:px-8 sm:pt-16">
      <div className="grid gap-10 lg:grid-cols-[1.15fr_0.85fr] lg:items-center">
        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.18em] text-primary">
            {"PENDEKIN · URL SHORTENER"->React.string}
          </p>
          <h1
            className="mt-4 max-w-2xl font-display text-4xl font-semibold leading-tight tracking-tight sm:text-5xl">
            {"Ubah URL panjang menjadi tautan yang mudah dikelola."->React.string}
          </h1>
          <p className="mt-5 max-w-xl text-base leading-7 text-muted-foreground sm:text-lg">
            {"Buat tautan pendek, tentukan sendiri teks di akhir alamat, dan pantau jumlah klik dari satu tempat. Semua data tersimpan di SQLite dan siap dipakai langsung."->React.string}
          </p>
          <Joyco.Cluster className="mt-7 flex-wrap gap-3" align="center">
            <span className="rounded-md bg-primary/10 px-3 py-1.5 text-xs font-medium text-primary">
              {"Teks kustom"->React.string}
            </span>
            <span className="rounded-md bg-muted px-3 py-1.5 text-xs font-medium text-muted-foreground">
              {"Pelacakan klik"->React.string}
            </span>
            <span className="rounded-md bg-muted px-3 py-1.5 text-xs font-medium text-muted-foreground">
              {"SQLite lokal"->React.string}
            </span>
          </Joyco.Cluster>
        </div>

        <div className="rounded-xl border border-border bg-card p-6 shadow-sm">
          <Joyco.Cluster align="center">
            <p
              className="text-xs font-semibold uppercase tracking-[0.16em] text-muted-foreground">
              {"PRATINJAU"->React.string}
            </p>
            <Joyco.Filler />
            <span className="rounded-full bg-muted px-2 py-0.5 text-[10px] font-medium text-muted-foreground">
              {"CONTOH"->React.string}
            </span>
          </Joyco.Cluster>
          <div className="mt-5 space-y-3">
            <div className="rounded-lg border border-border bg-background p-4">
              <p className="text-[11px] font-medium text-muted-foreground">{"URL tujuan"->React.string}</p>
              <p className="mt-1 truncate font-mono text-sm text-foreground">
                {"https://contoh.com/laporan/tahunan/2026"->React.string}
              </p>
            </div>
            <div className="flex justify-center text-muted-foreground/60">{"↓"->React.string}</div>
            <div className="rounded-lg border border-primary/20 bg-primary/5 p-4">
              <p className="text-[11px] font-medium text-primary">{"Tautan pendek"->React.string}</p>
              <p className="mt-1 truncate font-mono text-sm font-semibold text-primary">
                {"https://domain-anda/laporan-2026"->React.string}
              </p>
            </div>
          </div>
        </div>
      </div>
    </section>

    <main className="mx-auto max-w-6xl px-5 pb-16 sm:px-8">
      <section className="rounded-xl border border-border bg-card shadow-sm">
        <div className="border-b border-border px-6 py-5 sm:px-8">
          <p className="text-xs font-semibold uppercase tracking-[0.16em] text-primary">
            {"01 / BUAT TAUTAN"->React.string}
          </p>
          <h2 className="mt-1 font-display text-xl font-semibold tracking-tight">
            {"Buat tautan baru"->React.string}
          </h2>
          <p className="mt-1 text-sm text-muted-foreground">
            {"Isi tujuan tautan dan tentukan akhiran yang mudah dikenali."->React.string}
          </p>
        </div>

        <form
          className="px-6 py-6 sm:px-8"
          onSubmit={event => {
            let _ = handleSubmit(event)
          }}>
          <div className="grid gap-6 lg:grid-cols-2">
            <div className="lg:col-span-2">
              <label className="block text-sm font-medium" htmlFor="original-url">
                {"URL tujuan"->React.string}
              </label>
              <input
                id="original-url"
                type_="text"
                required={true}
                autoComplete="url"
                placeholder="https://contoh.com/artikel/yang/panjang"
                value=originalUrl
                onChange={event => setOriginalUrl(_ => event->eventValue)}
                disabled={saving}
                className="mt-2 h-11 w-full rounded-md border border-input bg-background px-3 font-mono text-sm outline-none transition-colors placeholder:text-muted-foreground/60 focus:border-primary focus:ring-2 focus:ring-primary/20"
              />
              <p className="mt-2 text-xs text-muted-foreground">
                {"Harus dimulai dengan http:// atau https://."->React.string}
              </p>
            </div>

            <div>
              <label className="block text-sm font-medium" htmlFor="short-code">
                {"Teks kustom tautan"->React.string}
                <span className="ml-2 font-normal text-muted-foreground">{"Opsional"->React.string}</span>
              </label>
              <div
                className="mt-2 flex h-11 items-stretch overflow-hidden rounded-md border border-input bg-background transition-colors focus-within:border-primary focus-within:ring-2 focus-within:ring-primary/20">
                <span
                  className="flex items-center border-r border-input bg-muted px-3 font-mono text-xs text-muted-foreground">
                  {" /"->React.string}
                </span>
                <input
                  id="short-code"
                  type_="text"
                  pattern="[A-Za-z0-9_\\-]{3,64}"
                  placeholder="misalnya laporan-2026"
                  value=shortCode
                  onChange={event => setShortCode(_ => event->eventValue)}
                  disabled={saving}
                  className="min-w-0 flex-1 bg-transparent px-3 font-mono text-sm outline-none placeholder:text-muted-foreground/60"
                />
              </div>
              <p className="mt-2 text-xs leading-5 text-muted-foreground">
                {"3–64 karakter: huruf, angka, tanda hubung, atau garis bawah. Kosongkan untuk kode otomatis."->React.string}
              </p>
              <div className="mt-3 rounded-md bg-muted/60 px-3 py-2">
                <p className="text-[11px] font-medium text-muted-foreground">{"Pratinjau"->React.string}</p>
                <p className="mt-0.5 truncate font-mono text-xs font-medium text-foreground">
                  {previewUrl->React.string}
                </p>
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium" htmlFor="description">
                {"Label internal"->React.string}
                <span className="ml-2 font-normal text-muted-foreground">{"Opsional"->React.string}</span>
              </label>
              <input
                id="description"
                type_="text"
                placeholder="Contoh: kampanye email Maret"
                value=description
                onChange={event => setDescription(_ => event->eventValue)}
                disabled={saving}
                className="mt-2 h-11 w-full rounded-md border border-input bg-background px-3 text-sm outline-none transition-colors placeholder:text-muted-foreground/60 focus:border-primary focus:ring-2 focus:ring-primary/20"
              />
              <p className="mt-2 text-xs text-muted-foreground">
                {"Membantu Anda mengenali tautan saat melihat daftar."->React.string}
              </p>
            </div>
          </div>

          {error != ""
            ? <div
                className="mt-6 rounded-md border border-destructive/20 bg-destructive/5 px-4 py-3 text-sm text-destructive"
                role="alert">
                {error->React.string}
              </div>
            : React.null}
          {notice != ""
            ? <div
                className="mt-6 rounded-md border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800"
                role="status">
                {notice->React.string}
              </div>
            : React.null}

          <Joyco.Cluster
            className="mt-7 flex-wrap gap-4 border-t border-border pt-6"
            align="center">
            <Joyco.Button
              className="h-10 rounded-md bg-primary px-5 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50">
              {saving ? "Menyimpan..."->React.string : "Buat tautan"->React.string}
            </Joyco.Button>
            <span className="text-xs text-muted-foreground">
              {"Akhiran tautan dapat Anda tentukan sendiri atau dibuat otomatis."->React.string}
            </span>
          </Joyco.Cluster>
        </form>
      </section>

      <section className="mt-10">
        <Joyco.Cluster className="flex-wrap gap-3" align="end">
          <div>
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-primary">
              {"02 / DAFTAR"->React.string}
            </p>
            <h2 className="mt-1 font-display text-xl font-semibold tracking-tight">
              {"Tautan tersimpan"->React.string}
            </h2>
            <p className="mt-1 text-sm text-muted-foreground">
              {"Kelola semua tautan yang sudah Anda buat."->React.string}
            </p>
          </div>
          <Joyco.Filler />
          <span className="rounded-full bg-muted px-3 py-1 text-xs font-medium text-muted-foreground">
            {`${items->Array.length->Int.toString} tautan`->React.string}
          </span>
        </Joyco.Cluster>

        <div className="mt-5 overflow-hidden rounded-xl border border-border bg-card shadow-sm">
          {loading
            ? <div className="px-6 py-16 text-center text-sm text-muted-foreground">
                {"Memuat tautan..."->React.string}
              </div>
            : items->Array.length == 0
            ? <div className="px-6 py-16 text-center">
                <div
                  className="mx-auto flex h-10 w-10 items-center justify-center rounded-lg bg-muted font-display text-lg font-semibold text-muted-foreground">
                  {"↗"->React.string}
                </div>
                <p className="mt-4 text-sm font-semibold">{"Belum ada tautan"->React.string}</p>
                <p className="mt-1 text-sm text-muted-foreground">
                  {"Buat tautan pertama Anda menggunakan formulir di atas."->React.string}
                </p>
              </div>
            : <div>
                <div
                  className="hidden grid-cols-[minmax(0,1.4fr)_minmax(0,1.6fr)_4rem_7rem_auto] gap-4 border-b border-border bg-muted/40 px-6 py-3 text-[11px] font-semibold uppercase tracking-wider text-muted-foreground md:grid">
                  <span>{"Tautan pendek"->React.string}</span>
                  <span>{"Tujuan"->React.string}</span>
                  <span>{"Klik"->React.string}</span>
                  <span>{"Dibuat"->React.string}</span>
                  <span>{"Aksi"->React.string}</span>
                </div>
                {items
                ->Array.map(item =>
                  <div
                    key={item.Url.id->Int.toString}
                    className="grid gap-4 border-b border-border px-6 py-4 last:border-b-0 md:grid-cols-[minmax(0,1.4fr)_minmax(0,1.6fr)_4rem_7rem_auto] md:items-center">
                    <div className="min-w-0">
                      <p
                        className="mb-1 text-[10px] font-semibold uppercase tracking-wider text-muted-foreground md:hidden">
                        {"Tautan pendek"->React.string}
                      </p>
                      <a
                        href={item.Url.short_url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="break-all font-mono text-sm font-medium text-primary underline-offset-4 hover:underline">
                        {item.Url.short_url->React.string}
                      </a>
                      {item.Url.description == ""
                        ? React.null
                        : <p className="mt-1 truncate text-xs text-muted-foreground">
                            {item.Url.description->React.string}
                          </p>}
                    </div>
                    <div className="min-w-0">
                      <p
                        className="mb-1 text-[10px] font-semibold uppercase tracking-wider text-muted-foreground md:hidden">
                        {"Tujuan"->React.string}
                      </p>
                      <p
                        className="truncate font-mono text-xs text-muted-foreground"
                        title=item.Url.original_url>
                        {item.Url.original_url->React.string}
                      </p>
                    </div>
                    <div>
                      <p
                        className="mb-1 text-[10px] font-semibold uppercase tracking-wider text-muted-foreground md:hidden">
                        {"Klik"->React.string}
                      </p>
                      <p className="font-mono text-sm">
                        {item.Url.clicks->Int.toString->React.string}
                      </p>
                    </div>
                    <div>
                      <p
                        className="mb-1 text-[10px] font-semibold uppercase tracking-wider text-muted-foreground md:hidden">
                        {"Dibuat"->React.string}
                      </p>
                      <p className="font-mono text-xs text-muted-foreground">
                        {item.Url.created_at->String.slice(~start=0, ~end=10)->React.string}
                      </p>
                    </div>
                    <Joyco.Cluster className="gap-2" align="center">
                      <Joyco.ActionHintEmitter align="end" className="shrink-0">
                        <CopyAction
                          item=item
                          copied={copiedCode == item.Url.short_code}
                          onCopy={(item, notify) => {
                            let _ = handleCopy(item, notify)
                          }}
                        />
                      </Joyco.ActionHintEmitter>
                      <Joyco.Button
                        variant="outline"
                        size="sm"
                        title="Hapus tautan"
                        className="h-8 rounded-md border-border bg-card px-3 text-xs font-medium text-destructive transition-colors hover:bg-destructive/5"
                        onClick={_ => {
                          let _ = handleDelete(item)
                        }}>
                        {"Hapus"->React.string}
                      </Joyco.Button>
                    </Joyco.Cluster>
                  </div>
                )
                ->React.array}
              </div>}
        </div>
      </section>
    </main>

    <footer className="border-t border-border bg-card">
      <Joyco.Cluster
        className="mx-auto max-w-6xl flex-wrap gap-3 px-5 py-6 text-xs text-muted-foreground sm:px-8"
        align="center">
        <span>{"Pendekin — URL shortener"->React.string}</span>
        <Joyco.Filler />
        <span>{"Dibangun dengan Go, SQLite, dan ReScript."->React.string}</span>
      </Joyco.Cluster>
    </footer>
  </div>
}
