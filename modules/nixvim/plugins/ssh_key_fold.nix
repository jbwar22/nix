{ ... }:

{
  autoGroups.ssh_authorized_keys_conceal = {
    clear = true;
  };

  autoCmd = [
    {
      event = [ "BufRead" "BufNewFile" ];
      group = "ssh_authorized_keys_conceal";
      pattern = "*/authorized_keys";
      callback.__raw = ''
        function()
          vim.opt_local.wrap = false
          vim.opt_local.conceallevel = 2
          vim.opt_local.concealcursor = "n"
          vim.fn.matchadd("Conceal", [[\v(ssh-.{25}|ecdsa-.{23})\zs\S+\ze\S{10}]], 10, -1, { conceal = "…" })
        end
      '';
    }
  ];
}
