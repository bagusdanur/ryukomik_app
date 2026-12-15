module.exports = { apps: [{
  name: 'ryukomik-app-api', cwd: __dirname, script: 'src/start.mjs',
  node_args: '--env-file=.env', instances: 1, exec_mode: 'fork',
  max_memory_restart: '160M', time: true,
}] };
