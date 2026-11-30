// ReScript bindings for the JOYCO Hub components installed with shadcn.
// Components live in src/components and are imported through the `@` Vite alias.

module Cluster = {
  @module("@/components/ui/cluster") @react.component
  external make: (
    ~children: React.element,
    ~className: string=?,
    ~display: string=?,
    ~direction: string=?,
    ~align: string=?,
    ~wrap: bool=?,
    ~bg: string=?,
  ) => React.element = "Cluster"
}

module Filler = {
  @module("@/components/ui/cluster") @react.component
  external make: (~className: string=?) => React.element = "Filler"
}

module Button = {
  @module("@/components/ui/button") @react.component
  external make: (
    ~children: React.element,
    ~className: string=?,
    ~variant: string=?,
    ~size: string=?,
    ~title: string=?,
    ~disabled: bool=?,
    ~onClick: ReactEvent.Mouse.t => unit=?,
  ) => React.element = "Button"
}

module ScrambleButton = {
  @module("@/components/scramble-button") @react.component
  external make: (
    ~text: string,
    ~className: string=?,
    ~variant: string=?,
    ~size: string=?,
    ~disabled: bool=?,
    ~onClick: ReactEvent.Mouse.t => unit=?,
    ~chars: string=?,
    ~duration: float=?,
    ~cycles: int=?,
    ~chance: float=?,
    ~overflow: bool=?,
    ~scramble: bool=?,
  ) => React.element = "ScrambleButton"
}

module ActionHintEmitter = {
  @module("@/components/action-hint") @react.component
  external make: (
    ~children: React.element,
    ~className: string=?,
    ~align: string=?,
    ~margin: int=?,
    ~duration: int=?,
  ) => React.element = "ActionHintEmitter"
}

type actionHint = {emit: React.element => unit}

@module("@/components/action-hint")
external useActionHint: unit => actionHint = "useActionHint"

module Marquee = {
  @module("@/components/marquee") @react.component
  external make: (
    ~children: React.element,
    ~speed: float=?,
    ~speedFactor: float=?,
    ~direction: int=?,
    ~play: bool=?,
    ~rootClassName: string=?,
    ~marqueeClassName: string=?,
  ) => React.element = "Marquee"
}

module Magnetic = {
  module Root = {
    @module("@/components/magnetic") @react.component
    external make: (
      ~children: React.element,
      ~className: string=?,
      ~strength: float=?,
      ~ease: int=?,
    ) => React.element = "Root"
  }

  module Inner = {
    @module("@/components/magnetic") @react.component
    external make: (~children: React.element, ~className: string=?) => React.element =
      "Inner"
  }
}
