open Vitest
open Bindings
open ReactTestingLibrary
open JsDom

testAsync("renders URL shortener", async t => {
  t->assertions(3)
  render(<App />)
  screen
  ->getByText("Ubah URL panjang menjadi tautan yang mudah dikelola.")
  ->expect
  ->toBeInTheDocument
  screen->getByText("Teks kustom tautan")->expect->toBeInTheDocument
  let button = await screen->findByText("Buat tautan")
  button->expect->toBeInTheDocument
})
