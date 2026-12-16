export async function renderPage(id, host, ctx) {
  const title = document.createElement('h2');
  title.textContent = 'Contador personal';
  const button = document.createElement('button');
  const output = document.createElement('output');
  button.textContent = 'Sumar uno';
  host.append(title, button, output);
  async function update(action) {
    button.disabled = true;
    try {
      output.textContent = ' Total: ' + await ctx.invoke(action);
    } catch (error) {
      output.textContent = error.message;
    } finally {
      button.disabled = false;
    }
  }
  button.onclick = () => update('increment');
  await update('read');
}
