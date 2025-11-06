defmodule NodoCliente do
  @nombre_servicio_local :servicio_cliente
  @servicio_local {@nombre_servicio_local, :nodocliente@cliente}
  @nodo_remoto :nodoservidor@servidor
  @servicio_remoto {:servicio_trabajos, @nodo_remoto}

  def main() do
    Util.mostrar_mensaje("NODO CLIENTE INICIADO")
    registrar_servicio(@nombre_servicio_local)
    establecer_conexion(@nodo_remoto)
    |> iniciar_interaccion()
  end

  defp registrar_servicio(nombre_servicio_local) do
    Process.register(self(), nombre_servicio_local)
  end

  defp establecer_conexion(nodo_remoto) do
    Node.connect(nodo_remoto)
  end

  defp iniciar_interaccion(false) do
    Util.mostrar_error("No fue posible conectar con el servidor.")
  end

  defp iniciar_interaccion(true) do
    Util.mostrar_mensaje("Conectado al servidor correctamente.")
    solicitar_trabajos()
  end

  defp solicitar_trabajos() do
    send(@servicio_remoto, {@servicio_local, {:listar_trabajos}})
    recibir_trabajos()
  end

  defp recibir_trabajos() do
    receive do
      {:trabajos, lista} ->
        mostrar_trabajos(lista)
        seleccionar_trabajo(lista)
    end
  end

  defp mostrar_trabajos(lista) do
    Util.mostrar_mensaje("\nLista de trabajos de grado disponibles:")
    Enum.with_index(lista, 1)
    |> Enum.each(fn {trabajo, indice} ->
      IO.puts("#{indice}. #{trabajo}")
    end)
  end

  defp seleccionar_trabajo(lista) do
    IO.puts("\nSeleccione el número del trabajo para ver sus autores:")
    indice = String.trim(IO.gets("> ")) |> String.to_integer()

    if indice > 0 and indice <= length(lista) do
      titulo = Enum.at(lista, indice - 1)
      consultar_autores(titulo)
    else
      Util.mostrar_error("Selección inválida, intente de nuevo.")
      seleccionar_trabajo(lista)
    end
  end

  defp consultar_autores(titulo) do
    send(@servicio_remoto, {@servicio_local, {:autores, titulo}})
    recibir_autores(titulo)
  end

  defp recibir_autores(titulo) do
    receive do
      {:autores, lista} ->
        mostrar_autores(titulo, lista)
    end
  end

  defp mostrar_autores(titulo, lista) do
    Util.mostrar_mensaje("\nAutores del trabajo: #{titulo}")
    Enum.each(lista, fn autor ->
      IO.puts("- #{autor["nombre"]} #{autor["apellidos"]} (#{autor["cedula"]})")
      IO.puts("  Programa: #{autor["programa"]}")
      IO.puts("  Título: #{autor["titulo"]}")
    end)
    Util.mostrar_mensaje("\nConsulta finalizada.")
  end
end

NodoCliente.main()
