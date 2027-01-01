// 草稿還沒有公開網址。這支把下載好的檔案放在本機，並把 release.json、Homebrew、Scoop 的網址改指到本機，內容與雜湊不變。
// node tests/serve.mjs <檔案夾> <連接埠>
import { createServer } from 'node:http'
import { createReadStream, existsSync, readFileSync, writeFileSync, statSync, mkdirSync } from 'node:fs'
import { join, basename } from 'node:path'
const [dir, port] = process.argv.slice(2), here = `http://127.0.0.1:${port}`
const local = t => t.replace(/https:\/\/github\.com\/SR0725\/homebrew-mote\/releases\/download\/v[^/"]+\//g, here + '/')
const feed = local(readFileSync(join(dir, 'release.json'), 'utf8'))
mkdirSync(join(dir, 'local'), { recursive: true })
writeFileSync(join(dir, 'local/mote.rb'), local(readFileSync('Casks/mote.rb', 'utf8')))
if (existsSync('bucket/mote.json')) writeFileSync(join(dir, 'local/mote.json'), local(readFileSync('bucket/mote.json', 'utf8')))
const bad = JSON.parse(feed); for (const f of Object.values(bad.files)) f.sha256 = '0'.repeat(64)
createServer((req, res) => {
  const name = basename(new URL(req.url, here).pathname)
  const text = name === 'release.json' ? feed : name === 'wrong.json' ? JSON.stringify(bad) : null
  if (text) return res.writeHead(200, { 'content-type': 'application/json; charset=utf-8' }).end(text)
  const path = join(dir, name), info = statSync(path, { throwIfNoEntry: false })
  if (!info?.isFile()) return res.writeHead(404).end()
  res.writeHead(200, { 'content-type': /\.(sh|ps1)$/.test(name) ? 'text/plain; charset=utf-8' : 'application/octet-stream', 'content-length': info.size })
  req.method === 'HEAD' ? res.end() : createReadStream(path).pipe(res)
}).listen(port, '127.0.0.1', () => console.log(here))
