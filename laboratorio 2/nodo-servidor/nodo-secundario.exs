defmodule NodoServidor do
  @nombre_servicio_local :servicio_trabajos
  @directorio "datos"
  @archivo_autores Path.join(@directorio, "autores.csv")
  @archivo_trabajos Path.join(@directorio, "trabajos.csv")

  def main() do
    Util.mostrar_mensaje("PROCESO SERVIDOR INICIADO")
    Process.register(self(), @nombre_servicio_local)
    datos = cargar_o_ingresar_datos()
    procesar_mensajes(datos)
  end

  # ======================================================
  # CARGA O INGRESO MANUAL DE DATOS
  # ======================================================
  defp cargar_o_ingresar_datos() do
    # Crear carpeta si no existe
    File.mkdir_p!(@directorio)

    autores_existe = File.exists?(@archivo_autores)
    trabajos_existe = File.exists?(@archivo_trabajos)

    if autores_existe and trabajos_existe do
      Util.mostrar_mensaje("Cargando datos desde archivos CSV...")

      autores = leer_csv(@archivo_autores)
      trabajos = leer_csv(@archivo_trabajos)

      if autores == [] or trabajos == [] do
        Util.mostrar_error("Archivos vacíos o corruptos. Se ingresarán los datos manualmente.")
        ingresar_datos_manualmente()
      else
        Util.mostrar_mensaje("Datos cargados correctamente.")
        %{autores: autores, trabajos: trabajos}
      end
    else
      Util.mostrar_mensaje("No existen archivos de datos. Se ingresarán manualmente.")
      ingresar_datos_manualmente()
    end
  end

  # ======================================================
  # LECTURA DE ARCHIVOS CSV
  # ======================================================
  defp leer_csv(ruta) do
    case File.read(ruta) do
      {:ok, contenido} ->
        lineas = String.split(contenido, "\n", trim: true)

        if length(lineas) > 1 do
          [cabecera | filas] = lineas
          claves = String.split(cabecera, ",") |> Enum.map(&String.trim/1)

          Enum.map(filas, fn fila ->
            valores = String.split(fila, ",") |> Enum.map(&String.trim/1)
            Enum.zip(claves, valores) |> Enum.into(%{})
          end)
        else
          []
        end

      {:error, _} ->
        []
    end
  end

  # ======================================================
  # INGRESO MANUAL DE DATOS
  # ======================================================
  defp ingresar_datos_manualmente() do
    autores = ingresar_autores()
    trabajos = ingresar_trabajos(autores)
    guardar_datos(autores, trabajos)
    %{autores: autores, trabajos: trabajos}
  end

  defp ingresar_autores() do
    Util.mostrar_mensaje("\n--- INGRESO DE AUTORES ---")
    cantidad = solicitar_numero("¿Cuántos autores desea ingresar? (mínimo 5): ", 5)

    Enum.map(1..cantidad, fn i ->
      IO.puts("\n>>> AUTOR #{i} <<<")
      %{
        "cedula" => solicitar_dato("Cédula: "),
        "nombre" => solicitar_dato("Nombre: "),
        "apellidos" => solicitar_dato("Apellidos: "),
        "programa" => solicitar_dato("Programa académico: "),
        "titulo" => solicitar_dato("Título profesional: ")
      }
    end)
  end

  defp ingresar_trabajos(autores) do
    Util.mostrar_mensaje("\n--- INGRESO DE TRABAJOS DE GRADO ---")
    cantidad = solicitar_numero("¿Cuántos trabajos desea ingresar? (mínimo 3): ", 3)

    Enum.map(1..cantidad, fn i ->
      IO.puts("\n>>> TRABAJO #{i} <<<")

      %{
        "fecha" => solicitar_fecha(),
        "titulo" => solicitar_dato("Título del trabajo: "),
        "descripcion" => solicitar_dato("Descripción: "),
        "autores" => seleccionar_autores(autores)
      }
    end)
  end

  # ======================================================
  # VALIDACIONES Y UTILIDADES DE ENTRADA
  # ======================================================
  defp solicitar_dato(msg) do
    IO.write(msg)
    String.trim(IO.gets(""))
  end

  defp solicitar_numero(msg, minimo) do
    IO.write(msg)
    entrada = String.trim(IO.gets(""))

    case Integer.parse(entrada) do
      {num, _} when num >= minimo -> num
      _ ->
        Util.mostrar_error("Debe ingresar un número mayor o igual a #{minimo}.")
        solicitar_numero(msg, minimo)
    end
  end

  defp solicitar_fecha() do
    fecha = solicitar_dato("Fecha (YYYY-MM-DD): ")
    if validar_fecha(fecha), do: fecha, else: (Util.mostrar_error("Formato inválido."); solicitar_fecha())
  end

  defp validar_fecha(fecha) do
    case String.split(fecha, "-") do
      [a, m, d] ->
        String.length(a) == 4 and String.length(m) == 2 and String.length(d) == 2
      _ -> false
    end
  end

  defp seleccionar_autores(autores) do
    IO.puts("\nAutores disponibles:")
    Enum.each(autores, fn a -> IO.puts("[#{a["cedula"]}] #{a["nombre"]} #{a["apellidos"]}") end)

    IO.puts("Ingrese las cédulas separadas por ';' (mínimo 2):")
    cedulas = String.split(String.trim(IO.gets("> ")), ";") |> Enum.map(&String.trim/1)

    if length(cedulas) >= 2 and autores_validos?(cedulas, autores) do
      Enum.join(cedulas, ";")
    else
      Util.mostrar_error("Debe seleccionar al menos 2 autores válidos.")
      seleccionar_autores(autores)
    end
  end

  defp autores_validos?(cedulas, autores) do
    disponibles = Enum.map(autores, & &1["cedula"])
    Enum.all?(cedulas, fn c -> c in disponibles end)
  end

  # ======================================================
  # GUARDADO DE DATOS EN CSV
  # ======================================================
  defp guardar_datos(autores, trabajos) do
    File.mkdir_p!(@directorio)
    guardar_csv(@archivo_autores, autores, ["cedula","nombre","apellidos","programa","titulo"])
    guardar_csv(@archivo_trabajos, trabajos, ["fecha","titulo","descripcion","autores"])

    Util.mostrar_mensaje("\n✓ Datos guardados correctamente en archivos CSV.")
  end

  defp guardar_csv(ruta, lista, headers) do
    contenido =
      [Enum.join(headers, ",")] ++
      Enum.map(lista, fn fila -> Enum.map(headers, &fila[&1]) |> Enum.join(",") end)
    File.write!(ruta, Enum.join(contenido, "\n"))
  end

  # ======================================================
  # PROCESAMIENTO DE MENSAJES CLIENTE-SERVIDOR
  # ======================================================
  defp procesar_mensajes(datos) do
    receive do
      {origen, {:listar_trabajos}} ->
        lista = Enum.map(datos.trabajos, & &1["titulo"])
        send(origen, {:trabajos, lista})
        procesar_mensajes(datos)

      {origen, {:autores, titulo}} ->
        autores = obtener_autores(titulo, datos)
        send(origen, {:autores, autores})
        procesar_mensajes(datos)

      :fin ->
        Util.mostrar_mensaje("Servidor finalizado.")
    end
  end

  defp obtener_autores(titulo, %{trabajos: trabajos, autores: autores}) do
    case Enum.find(trabajos, &(&1["titulo"] == titulo)) do
      nil -> []
      trabajo ->
        cedulas = String.split(trabajo["autores"], ";") |> Enum.map(&String.trim/1)
        Enum.filter(autores, fn a -> a["cedula"] in cedulas end)
    end
  end
end

NodoServidor.main()
