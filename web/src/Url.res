type item = {
  id: int,
  original_url: string,
  short_code: string,
  short_url: string,
  description: string,
  clicks: int,
  created_at: string,
}

type listResponse = {data: array<item>}
type itemResponse = {data: item}
type messageResponse = {message: string}

@send external responseJson: Webapi.Fetch.response => Js.Promise.t<'a> = "json"
@send external responseText: Webapi.Fetch.response => Js.Promise.t<string> = "text"
@val external clipboard: 'a = "navigator"
@send external clipboardWriteText: ('a, string) => Js.Promise.t<unit> = "writeText"

let errorMessage = payload =>
  switch payload->JSON.Classify.classify {
  | Object(dict) =>
    switch dict->Dict.get("message")->Option.flatMap(JSON.Decode.string) {
    | Some(message) => message
    | None => "Permintaan gagal"
    }
  | _ => "Permintaan gagal"
  }

let messageFromText = text => {
  let trimmed = text->String.trim
  if trimmed == "" {
    "Permintaan gagal"
  } else {
    try {
      trimmed->JSON.parseExn->errorMessage
    } catch {
    | _ => trimmed
    }
  }
}

let request = async (path, init) => {
  let response = await Webapi.Fetch.fetchWithInit(path, init)
  if response->Webapi.Fetch.Response.ok {
    Ok(await response->responseJson)
  } else {
    let text = await response->responseText
    Error(text->messageFromText)
  }
}

let jsonHeaders = () => Webapi.Fetch.HeadersInit.make({"Content-Type": "application/json"})

let list = async () => {
  let init = Webapi.Fetch.RequestInit.make(~method_=Webapi.Fetch.Get, ())
  let result: result<listResponse, string> = await request("/api/urls", init)
  result
}

let create = async (~originalUrl, ~shortCode, ~description) => {
  let body = JSON.stringifyAny({
    "original_url": originalUrl,
    "short_code": shortCode,
    "description": description,
  })->Option.getExn
  let init = Webapi.Fetch.RequestInit.make(
    ~method_=Webapi.Fetch.Post,
    ~headers=jsonHeaders(),
    ~body=Webapi.Fetch.BodyInit.make(body),
    (),
  )
  let result: result<itemResponse, string> = await request("/api/urls", init)
  result
}

let remove = async (id: int) => {
  let init = Webapi.Fetch.RequestInit.make(~method_=Webapi.Fetch.Delete, ())
  let result: result<messageResponse, string> = await request(
    `/api/urls/${id->Int.toString}`,
    init,
  )
  result
}

let copy = async text => {
  try {
    await clipboard->clipboardWriteText(text)
    true
  } catch {
  | _ => false
  }
}
